import { readFile, realpath, stat } from 'node:fs/promises';
import { extname, isAbsolute, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';
import { ApiError } from './input.mjs';

const webRoot = fileURLToPath(new URL('../build/web/', import.meta.url));
const mediaTypes = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.woff2': 'font/woff2',
};

export async function serveWeb(path, response) {
  const missing = new ApiError(404, 'Halaman tidak ditemukan.');
  try {
    const file = path === '/' ? 'index.html' : decodeURIComponent(path.slice(1));
    if (!path.startsWith('/') || /[\\:\0]/.test(file) ||
        file.split('/').some(part => !part || part.startsWith('.'))) {
      throw missing;
    }
    // Resolve junctions and symlinks before checking containment.
    const root = await realpath(webRoot);
    const target = await realpath(join(root, file));
    const child = relative(root, target);
    if (child.startsWith('..') || isAbsolute(child) || !(await stat(target)).isFile()) {
      throw missing;
    }
    const content = await readFile(target);
    response.setHeader('Content-Type', mediaTypes[extname(child)] ?? 'application/octet-stream');
    response.setHeader('Cache-Control', 'no-cache');
    response.end(content);
  } catch (error) {
    if (error instanceof URIError || ['ENOENT', 'ENOTDIR', 'EINVAL'].includes(error.code)) {
      throw missing;
    }
    throw error;
  }
}
