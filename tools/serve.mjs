import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';

export const site = new URL('../artifacts/web/', import.meta.url);
export function serve(port = 8062, root = site) {
  const types = {html:'text/html; charset=utf-8', js:'text/javascript', wasm:'application/wasm',
    png:'image/png', pck:'application/octet-stream', css:'text/css; charset=utf-8', woff2:'font/woff2'};
  return createServer(async (req, res) => {
    const path = req.url.split('?')[0];
    const name = path === '/' ? 'index.html' : path.slice(1);
    if (!['GET','HEAD'].includes(req.method) || !/^(index(\.audio(\.position)?\.worklet|\.side)?\.(wasm|html|js|pck|png)|libdn2cpp\.wasm|lab\.(css|js)|JetBrainsMono-(Regular|Italic)\.woff2)$/.test(name)) {
      res.writeHead(404).end();
      return;
    }
    try {
      const file = await readFile(new URL(name,root));
      res.writeHead(200, {'Content-Type': types[name.split('.').pop()], 'Content-Length':file.length,
        'Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});
      res.end(req.method === 'HEAD' ? undefined : file);
    } catch { res.writeHead(404).end(); }
  }).listen(port, '127.0.0.1');
}

if (fileURLToPath(import.meta.url) === process.argv[1]) {
  const server = serve(Number(process.argv[2] || 8062));
  server.on('listening', () => console.log('MapSynth Lab  http://127.0.0.1:' + server.address().port + '/'));
}
