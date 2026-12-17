import { createCampusServer } from './api.mjs';

const host = process.env.HOST ?? '127.0.0.1';
const port = Number(process.env.PORT ?? 8787);
const server = await createCampusServer({
  host,
  dbPath: process.env.DB_PATH,
  studentPassword: process.env.STUDENT_PASSWORD,
  staffPassword: process.env.STAFF_PASSWORD,
  webOrigin: process.env.WEB_ORIGIN,
});
server.listen(port, host, () => {
  const address = host.includes(':') ? '[' + host + ']' : host;
  console.log('CampusReport berjalan di http://' + address + ':' + server.address().port);
});
