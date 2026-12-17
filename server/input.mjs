export class ApiError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

const categories = ['electronics', 'furniture', 'building', 'sanitation', 'other'];
const graphemes = new Intl.Segmenter('id', { granularity: 'grapheme' });

function field(value, label, limit) {
  if (typeof value !== 'string' || !value.trim()) {
    throw new ApiError(422, `${label} wajib diisi.`);
  }
  const text = value.trim();
  let length = 0;
  for (const _ of graphemes.segment(text)) {
    if (++length > limit) {
      throw new ApiError(422, `${label} maksimal ${limit} karakter.`);
    }
  }
  return text;
}

export function reportFields(body) {
  if (!categories.includes(body.category)) {
    throw new ApiError(422, 'Pilih kategori fasilitas yang tersedia.');
  }
  return {
    title: field(body.title, 'Judul', 80),
    location: field(body.location, 'Lokasi', 100),
    description: field(body.description, 'Deskripsi', 500),
    category: body.category,
  };
}

export async function readJson(request) {
  const type = request.headers['content-type']?.split(';')[0].trim().toLowerCase();
  if (type !== 'application/json') {
    throw new ApiError(415, 'Kirim data dalam format JSON.');
  }
  const chunks = [];
  let size = 0;
  for await (const chunk of request) {
    size += chunk.length;
    if (size > 64 * 1024) throw new ApiError(413, 'Ukuran data terlalu besar.');
    chunks.push(chunk);
  }
  let body;
  try {
    body = JSON.parse(Buffer.concat(chunks).toString('utf8'));
  } catch {
    throw new ApiError(400, 'Format JSON tidak valid.');
  }
  if (body === null || typeof body !== 'object' || Array.isArray(body)) {
    throw new ApiError(400, 'Data harus berupa objek JSON.');
  }
  return body;
}
