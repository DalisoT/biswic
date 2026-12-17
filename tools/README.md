# tools

## vercel-tunnel.js

Local CONNECT proxy that pins `*.vercel.app` to a Vercel edge that answers from this network.

**Why it exists.** The resolver on this machine is poisoned for `biswic.vercel.app`: it returns
`216.198.79.131` and `64.29.17.131`, while Google's public DNS returns the real `216.198.79.3` and
`64.29.17.131`... the genuine pair is `216.198.79.3` and `64.29.17.3`. Both addresses the resolver hands out
accept TCP but never complete TLS, so every request to the platform times out with `ERR_TIMED_OUT`.
`76.76.21.21` answers correctly, so the family is pinned to it.

**To use it:**

```powershell
node tools\vercel-tunnel.js 8901
```

then point the Windows proxy at it (Internet Settings -> Manual proxy):

```
ProxyEnable = 1
ProxyServer = 127.0.0.1:8901
ProxyOverride = localhost;127.*;<local>
```

Everything else is proxied normally; only `*.vercel.app` is pinned. If the machine reboots the tunnel dies and
the browser breaks on every site, because the proxy points at a dead port - restart the tunnel first, or set
`ProxyEnable = 0` to go direct.
