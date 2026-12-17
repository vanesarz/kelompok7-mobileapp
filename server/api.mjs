import { createServer } from 'node:http';
import { fileURLToPath } from 'node:url';
import { createAuth } from './auth.mjs';
import { ApiError, readJson } from './input.mjs';
import { openReports } from './reports.mjs';
import { serveWeb } from './web.mjs';

const defaultDb = fileURLToPath(new URL('./campus.sqlite', import.meta.url));
const localOrigin = /^https?:\/\/(?:localhost|127\.0\.0\.1|\[::1\])(?::\d{1,5})?$/;

function cors(request, response, webOrigin) {
  const origin = request.headers.origin;
  response.setHeader('Vary', 'Origin');
  if (!origin) return;
  if (!localOrigin.test(origin) && origin !== webOrigin) {
    throw new ApiError(403, 'Asal permintaan tidak diizinkan.');
  }
  response.setHeader('Access-Control-Allow-Origin', origin);
  response.setHeader('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
  response.setHeader('Access-Control-Allow-Headers', 'Authorization, Content-Type, Idempotency-Key');
}

function send(response, status, data) {
  if (data) response.setHeader('Content-Type', 'application/json; charset=utf-8');
  response.writeHead(status);
  response.end(data && JSON.stringify(data));
}

export async function createCampusServer({
  host = '127.0.0.1', dbPath = defaultDb, studentPassword, staffPassword, webOrigin, now,
} = {}) {
  const localDemo = ['127.0.0.1', 'localhost', '::1'].includes(host) &&
    (!webOrigin || localOrigin.test(webOrigin));
  const auth = await createAuth({ localDemo, studentPassword, staffPassword, now });
  const reports = openReports(dbPath);

  async function route(request, response) {
    const { method, headers } = request;
    const path = request.url.split('?')[0];
    if (method === 'GET' && !path.startsWith('/api/')) {
      return serveWeb(path, response);
    }
    cors(request, response, webOrigin);
    if (method === 'OPTIONS') return send(response, 204);
    if (method === 'POST' && path === '/api/login') {
      const session = await auth.login(await readJson(request), request.socket.remoteAddress);
      return send(response, 200, session);
    }

    if (method === 'POST' && path === '/api/logout') {
      auth.authenticate(headers.authorization).logout();
      return send(response, 204);
    }
    if (method === 'GET' && path === '/api/reports') {
      auth.authenticate(headers.authorization);
      return send(response, 200, { reports: reports.all() });
    }

    if (method === 'POST' && path === '/api/reports') {
      const body = await readJson(request);
      const { user } = auth.authenticate(headers.authorization);
      const report = reports.create(user, body, headers['idempotency-key']);
      return send(response, 201, { report });
    }
    const match = /^\/api\/reports\/(CR-\d{3,15})(\/advance)?$/.exec(path);
    if (match) {
      const [, id, advance] = match;
      const methods = advance ? { POST: 'advance' } : { PUT: 'edit', DELETE: 'delete' };
      const operation = methods[method];
      if (!operation) throw new ApiError(405, 'Metode tidak tersedia.');
      const body = await readJson(request);
      const { user } = auth.authenticate(headers.authorization);
      const report = reports.change(user, id, operation, body);
      if (operation === 'delete') return send(response, 204);
      return send(response, 200, { report });
    }
    throw new ApiError(404, 'Alamat API tidak ditemukan.');
  }

  const server = createServer({ requestTimeout: 15_000 }, async (request, response) => {
    response.setHeader('X-Content-Type-Options', 'nosniff');
    response.setHeader('Cache-Control', 'no-store');
    try {
      await route(request, response);
    } catch (error) {
      if (error instanceof ApiError) {
        send(response, error.status, { error: error.message });
      } else {
        console.error('CampusReport:', error.code ?? error.name);
        send(response, 500, { error: 'Server tidak dapat memproses permintaan.' });
      }
    }
  });
  server.once('close', reports.close);
  return server;
}
