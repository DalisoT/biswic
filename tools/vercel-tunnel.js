// Local CONNECT proxy that pins *.vercel.app to a reachable Vercel edge.
// The DNS resolver on this machine hands out blackholed Vercel IPs, so the
// family is pinned to an edge that answers. Everything else is proxied normally.
const http = require('http');
const net = require('net');

const PORT = Number(process.argv[2] || 8901);
const PIN = '76.76.21.21';

const server = http.createServer(function (req, res) {
  res.writeHead(400, { 'Content-Type': 'text/plain' });
  res.end('CONNECT proxy only');
});

server.on('connect', function (req, clientSocket, head) {
  const parts = req.url.split(':');
  const host = parts[0];
  const port = Number(parts[1] || 443);
  const pinned = host === 'vercel.app' || host.endsWith('.vercel.app');
  const target = pinned ? PIN : host;
  const upstream = net.connect(port, target, function () {
    clientSocket.write('HTTP/1.1 200 Connection Established\r\nProxy-Agent: biswic-tunnel\r\n\r\n');
    if (head && head.length) upstream.write(head);
    upstream.pipe(clientSocket);
    clientSocket.pipe(upstream);
  });
  upstream.on('error', function () { clientSocket.destroy(); });
  clientSocket.on('error', function () { upstream.destroy(); });
});

server.listen(PORT, '127.0.0.1', function () {
  console.log('tunnel on 127.0.0.1:' + PORT + ' - *.vercel.app pinned to ' + PIN);
});
