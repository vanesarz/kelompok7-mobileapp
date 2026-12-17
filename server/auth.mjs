import { randomBytes, scrypt, timingSafeEqual } from 'node:crypto';
import { promisify } from 'node:util';
import { ApiError } from './input.mjs';

const deriveKey = promisify(scrypt);
const sessionLifetime = 8 * 60 * 60 * 1000;
export const student = {
  id: 'student-demo', name: 'Nadia Putri', email: 'mahasiswa@demo.campus', role: 'student',
};
const staff = {
  id: 'staff-demo', name: 'Raka Pratama', email: 'petugas@demo.campus', role: 'staff',
};

async function account(user, password) {
  const salt = randomBytes(16);
  const hash = await deriveKey(password, salt, 64);
  return { user, salt, hash };
}

export async function createAuth({ localDemo, studentPassword, staffPassword, now = Date.now }) {
  if (localDemo) {
    studentPassword ??= 'campus123';
    staffPassword ??= 'campus123';
  } else if (
    !studentPassword || !staffPassword || studentPassword === staffPassword ||
    studentPassword.trim().length < 12 || staffPassword.trim().length < 12
  ) {
    throw new Error('Untuk akses jaringan, atur STUDENT_PASSWORD dan STAFF_PASSWORD berbeda, minimal 12 karakter.');
  }
  if (!studentPassword || !staffPassword || studentPassword.length > 256 || staffPassword.length > 256) {
    throw new Error('Kata sandi harus terdiri dari 1 hingga 256 karakter.');
  }
  const accounts = await Promise.all([account(student, studentPassword), account(staff, staffPassword)]);
  const sessions = new Map();
  const attempts = new Map();

  async function login({ email, password }, address) {
    if (typeof email !== 'string' || !email.trim() || email.length > 254 ||
        typeof password !== 'string' || !password || password.length > 256) {
      throw new ApiError(422, 'Isi email dan kata sandi yang valid.');
    }
    const time = now();
    for (const [key, entry] of attempts) {
      if (time >= entry.resetAt) attempts.delete(key);
    }
    for (const [key, session] of sessions) {
      if (time >= session.expiresAt) sessions.delete(key);
    }
    const counter = attempts.get(address) ?? { count: 0, resetAt: time + 60_000 };
    if (counter.count >= 10) {
      throw new ApiError(429, 'Terlalu banyak percobaan masuk. Coba lagi dalam satu menit.');
    }
    // Reserve before hashing so simultaneous requests share the same limit.
    counter.count++;
    attempts.set(address, counter);
    const match = accounts.find(entry => entry.user.email === email.trim().toLowerCase());
    const { salt, hash } = match ?? accounts[0];
    const candidate = await deriveKey(password, salt, hash.length);
    if (!timingSafeEqual(candidate, hash) || !match) {
      throw new ApiError(401, 'Email atau kata sandi tidak cocok.');
    }
    counter.count--;
    const token = randomBytes(32).toString('base64url');
    sessions.set(token, { user: match.user, expiresAt: now() + sessionLifetime });
    return { token, user: match.user };
  }

  function authenticate(header) {
    const token = /^Bearer ([\w-]+)$/i.exec(header)?.[1];
    const session = sessions.get(token);
    if (!session || session.expiresAt <= now()) {
      sessions.delete(token);
      throw new ApiError(401, 'Sesi telah berakhir. Silakan masuk kembali.');
    }
    return { user: session.user, logout: () => sessions.delete(token) };
  }

  return { login, authenticate };
}
