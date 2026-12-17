import { createHash } from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';
import { student } from './auth.mjs';
import { ApiError, reportFields } from './input.mjs';

function seed(db) {
  const now = Date.now();
  const event = (status, hours) => ({
    status, at: new Date(now - hours * 3600_000).toISOString(),
  });
  const insert = db.prepare('INSERT INTO reports(data) VALUES (?)');
  insert.run(JSON.stringify({
    ownerId: student.id, reporterName: student.name,
    title: 'Proyektor tidak menyala', location: 'Gedung A · Ruang 302',
    description: 'Lampu indikator mati meski kabel daya sudah terpasang.',
    category: 'electronics', history: [event('pending', 2)],
  }));
  insert.run(JSON.stringify({
    ownerId: student.id, reporterName: student.name,
    title: 'Keran wastafel bocor', location: 'Gedung B · Lantai 1',
    description: 'Air terus menetes setelah keran ditutup.',
    category: 'sanitation', history: [event('pending', 24), event('inProgress', 4)],
  }));
  insert.run(JSON.stringify({
    ownerId: 'student-guest', reporterName: 'Aldi Saputra',
    title: 'Kaki kursi baca longgar', location: 'Perpustakaan · Lantai 2',
    description: 'Kursi di dekat jendela bergoyang ketika diduduki.',
    category: 'furniture',
    history: [event('pending', 72), event('inProgress', 48), event('resolved', 19)],
  }));
}

function reportId(number) {
  return 'CR-' + String(number).padStart(3, '0');
}

function asReport({ number, version, data }) {
  return { id: reportId(number), version, ...JSON.parse(data) };
}

export function openReports(path) {
  const db = new DatabaseSync(path);
  db.exec('PRAGMA busy_timeout = 3000');

  // Hold the write lock through validation and commit, including retry records.
  function transaction(operation) {
    db.exec('BEGIN IMMEDIATE');
    try {
      const result = operation();
      db.exec('COMMIT');
      return result;
    } catch (error) {
      db.exec('ROLLBACK');
      throw error;
    }
  }

  transaction(() => {
    if (db.prepare('PRAGMA user_version').get().user_version === 0) {
      db.exec(`
        CREATE TABLE reports (
          number INTEGER PRIMARY KEY AUTOINCREMENT,
          version INTEGER NOT NULL DEFAULT 1,
          data TEXT NOT NULL
        );
        CREATE TABLE submissions (
          owner TEXT NOT NULL,
          request_key TEXT NOT NULL,
          digest TEXT NOT NULL,
          report_number INTEGER NOT NULL,
          PRIMARY KEY (owner, request_key)
        );
      `);
      seed(db);
      db.exec('PRAGMA user_version = 1');
    }
  });

  const list = db.prepare(`
    SELECT * FROM reports ORDER BY json_extract(data, '$.history[0].at') DESC, number DESC
  `);
  const find = db.prepare('SELECT * FROM reports WHERE number = ?');
  const insert = db.prepare('INSERT INTO reports(data) VALUES (?) RETURNING *');
  const update = db.prepare(`
    UPDATE reports SET data = ?, version = version + 1 WHERE number = ? RETURNING *
  `);
  const remove = db.prepare('DELETE FROM reports WHERE number = ?');
  const lookup = db.prepare('SELECT * FROM submissions WHERE owner = ? AND request_key = ?');
  const remember = db.prepare(`
    INSERT INTO submissions(owner, request_key, digest, report_number) VALUES (?, ?, ?, ?)
  `);

  function create(user, body, key) {
    if (user.role !== 'student') {
      throw new ApiError(403, 'Hanya mahasiswa yang dapat membuat laporan.');
    }
    if (key !== undefined && !/^[!-~]{1,128}$/.test(key)) {
      throw new ApiError(400, 'Kunci pengiriman tidak valid.');
    }
    const fields = reportFields(body);
    const digest = createHash('sha256').update(JSON.stringify(fields)).digest('hex');
    return transaction(() => {
      if (key) {
        const prior = lookup.get(user.id, key);
        if (prior) {
          const row = find.get(prior.report_number);
          if (prior.digest !== digest || !row) {
            throw new ApiError(409, 'Kunci pengiriman telah digunakan. Muat ulang daftar laporan.');
          }
          return asReport(row);
        }
      }
      const row = insert.get(JSON.stringify({
        ...fields, ownerId: user.id, reporterName: user.name,
        history: [{ status: 'pending', at: new Date().toISOString() }],
      }));
      if (key) remember.run(user.id, key, digest, row.number);
      return asReport(row);
    });
  }

  function change(user, id, operation, body) {
    const number = Number(id.slice(3));
    return transaction(() => {
      const row = find.get(number);
      if (!row || reportId(number) !== id) {
        throw new ApiError(404, 'Laporan tidak ditemukan.');
      }
      const data = JSON.parse(row.data);
      const allowed = operation === 'advance'
        ? user.role === 'staff'
        : user.role === 'student' && user.id === data.ownerId;
      if (!allowed) throw new ApiError(403, 'Kamu tidak dapat mengubah laporan ini.');
      if (!Number.isSafeInteger(body.version) || body.version < 1) {
        throw new ApiError(422, 'Versi laporan tidak valid.');
      }
      if (row.version !== body.version) {
        throw new ApiError(409, 'Laporan sudah berubah. Muat ulang untuk melihat versi terbaru.');
      }
      if (operation === 'delete') {
        remove.run(number);
        return;
      }
      if (operation === 'advance') {
        const next = { pending: 'inProgress', inProgress: 'resolved' }[data.history.at(-1).status];
        if (!next) throw new ApiError(409, 'Laporan sudah selesai ditangani.');
        data.history.push({ status: next, at: new Date().toISOString() });
      } else {
        Object.assign(data, reportFields(body));
      }
      return asReport(update.get(JSON.stringify(data), number));
    });
  }

  return {
    all: () => list.all().map(asReport),
    create, change,
    close: () => db.close(),
  };
}
