import assert from 'node:assert/strict';
import { once } from 'node:events';
import { mkdtemp, rmdir, unlink } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { createCampusServer } from './api.mjs';

const login = { email: 'mahasiswa@demo.campus', password: 'campus123' };
const fields = {
  title: 'Lampu koridor mati', category: 'building',
  location: 'Gedung C', description: 'Lampu dekat tangga mati.',
};

async function start(t, options = {}) {
  const server = await createCampusServer({ dbPath: ':memory:', ...options });
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  const base = 'http://127.0.0.1:' + server.address().port;
  async function close() {
    if (!server.listening) return;
    await new Promise(resolve => server.close(resolve));
  }
  t.after(close);

  async function request(method, path, status, { token, body, headers } = {}) {
    const response = await fetch(base + '/api' + path, {
      method,
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
        ...(token ? { Authorization: 'Bearer ' + token } : {}),
        ...headers,
      },
      body: JSON.stringify(body),
    });
    assert.equal(response.status, status, method + ' ' + path);
    if (status === 204) return;
    const result = await response.json();
    if (status >= 400) assert.equal(typeof result.error, 'string');
    return result;
  }
  return { base, request, close };
}

test('login, token expiry, logout and throttling', async t => {
  let time = Date.now();
  const { request } = await start(t, { now: () => time });
  await request('GET', '/reports', 401);
  const { user, token } = await request('POST', '/login', 200, {
    body: { ...login, email: ' MAHASISWA@DEMO.CAMPUS ', role: 'staff' },
  });
  assert.deepEqual(user, {
    id: 'student-demo', name: 'Nadia Putri', email: login.email, role: 'student',
  });
  await request('GET', '/reports', 401, { token: token + 'x' });
  await request('POST', '/logout', 204, { token });
  await request('GET', '/reports', 401, { token });
  const session = await request('POST', '/login', 200, { body: login });
  time += 8 * 60 * 60 * 1000;
  await request('GET', '/reports', 401, session);
  for (let attempt = 0; attempt < 10; attempt++) {
    await request('POST', '/login', 401, { body: { ...login, password: 'wrong' } });
  }
  await request('POST', '/login', 429, { body: login });
  time += 60_001;
  await request('POST', '/login', 200, { body: login });
});

test('report permissions, validation, idempotency and concurrent status changes', async t => {
  const { request, base } = await start(t);
  const { token } = await request('POST', '/login', 200, { body: login });
  const staff = await request('POST', '/login', 200, {
    body: { ...login, email: 'petugas@demo.campus' },
  });
  const { reports } = await request('GET', '/reports', 200, { token });
  assert.deepEqual(reports.map(r => r.history.at(-1).status), ['pending', 'inProgress', 'resolved']);
  await request('POST', '/reports', 403, { ...staff, body: fields });
  await request('PUT', '/reports/CR-003', 403, { token, body: { ...fields, version: 1 } });
  await request('DELETE', '/reports/CR-003', 403, { token, body: { version: 1 } });
  for (const invalid of [{ title: ' ' }, { location: 1 }, { category: 'water' }, { description: 'a'.repeat(501) }]) {
    await request('POST', '/reports', 422, { token, body: { ...fields, ...invalid } });
  }
  const submission = {
    token, headers: { 'Idempotency-Key': 'trace-123' },
    body: { ...fields, ownerId: staff.user.id, history: [{ status: 'resolved' }] },
  };
  const { report } = await request('POST', '/reports', 201, submission);
  assert.equal(report.id, 'CR-004');
  assert.equal(report.version, 1);
  assert.equal(report.ownerId, 'student-demo');
  assert.equal(report.history[0].status, 'pending');
  assert.deepEqual((await request('POST', '/reports', 201, submission)).report, report);
  await request('POST', '/reports', 409, { ...submission, body: { ...fields, title: 'Other' } });
  const path = '/reports/' + report.id;
  const body = { ...fields, title: 'Lampu tangga mati', version: 1 };
  await request('PUT', path, 403, { ...staff, body });
  await request('POST', path + '/advance', 403, { token, body });
  await request('PUT', path, 422, { token, body: fields });
  const edited = await request('PUT', path, 200, { token, body });
  assert.equal(edited.report.title, body.title);
  assert.equal(edited.report.version, 2);
  await request('DELETE', path, 409, { token, body });
  async function advance() {
    const response = await fetch(base + '/api' + path + '/advance', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + staff.token },
      body: JSON.stringify({ version: 2 }),
    });
    await response.text();
    return response.status;
  }
  assert.deepEqual((await Promise.all([advance(), advance()])).sort(), [200, 409]);
  const done = await request('POST', path + '/advance', 200, { ...staff, body: { version: 3 } });
  assert.deepEqual(done.report.history.map(e => e.status), ['pending', 'inProgress', 'resolved']);
  await request('POST', path + '/advance', 409, { ...staff, body: { version: 4 } });
  await request('DELETE', path, 204, { token, body: { version: 4 } });
  await request('POST', '/reports', 409, submission);
  assert.equal((await request('GET', '/reports', 200, staff)).reports.length, 3);
});

test('restart preserves reports and retry keys while invalidating sessions', async t => {
  const dir = await mkdtemp(join(tmpdir(), 'campus-report-'));
  const dbPath = join(dir, 'test.sqlite');
  const first = await start(t, { dbPath });
  const { token } = await first.request('POST', '/login', 200, { body: login });
  const headers = { 'Idempotency-Key': 'persist-1' };
  const firstResult = await first.request('POST', '/reports', 201, { token, headers, body: fields });
  await first.close();
  const second = await start(t, { dbPath });
  await second.request('GET', '/reports', 401, { token });
  const session = await second.request('POST', '/login', 200, { body: login });
  const retry = await second.request('POST', '/reports', 201, { ...session, headers, body: fields });
  assert.deepEqual(retry, firstResult);
  assert.equal((await second.request('GET', '/reports', 200, session)).reports.length, 4);
  await second.close();
  await unlink(dbPath);
  await rmdir(dir);
});

test('restrict browser origins, static paths and default credentials outside loopback', async t => {
  await assert.rejects(createCampusServer({ host: '0.0.0.0', dbPath: ':memory:' }), /STUDENT_PASSWORD/);
  const webOrigin = 'https://campus.example';
  await assert.rejects(createCampusServer({ webOrigin, dbPath: ':memory:' }), /STUDENT_PASSWORD/);
  const { base, request } = await start(t, {
    webOrigin, studentPassword: 'student-test-only', staffPassword: 'staff-test-only',
  });
  await request('POST', '/login', 401, { body: login });
  await request('POST', '/login', 200, { body: { ...login, password: 'student-test-only' } });
  for (const origin of ['https://campus.example', 'http://localhost:1234']) {
    const response = await fetch(base + '/api/reports', { method: 'OPTIONS', headers: { origin } });
    assert.equal(response.status, 204);
    assert.equal(response.headers.get('Access-Control-Allow-Origin'), origin);
  }
  await request('OPTIONS', '/reports', 403, { headers: { Origin: 'https://localhost.example' } });
  const escaped = await fetch(base + '/%2e%2e%2f%2e%2e%2fpubspec.yaml');
  assert.equal(escaped.status, 404);
});
