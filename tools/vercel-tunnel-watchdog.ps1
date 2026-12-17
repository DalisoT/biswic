# Keeps the Vercel tunnel alive and the Windows proxy pointed at it.
#
# The resolver on this machine is poisoned for biswic.vercel.app, so the platform is only
# reachable through tools/vercel-tunnel.js. If that process dies - or the machine reboots -
# the proxy would point at a dead port and every site in the browser would break. This
# watchdog restarts the tunnel and repairs the proxy settings.
#
# To stop it for good: delete the shortcut in
#   %APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\BISWIC Vercel Tunnel.cmd
# and set ProxyEnable = 0 in Internet Settings.

$ErrorActionPreference = 'SilentlyContinue'

$repo   = 'C:\Users\RICHARD_TEMBO\Desktop\Projects\biswic'
$tunnel = Join-Path $repo 'tools\vercel-tunnel.js'
$node   = 'C:\Program Files\nodejs\node.exe'
$port   = 8901
$key    = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'

while ($true) {
    $listening = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue
    if (-not $listening) {
        if (Test-Path $tunnel) {
            Start-Process -FilePath $node -ArgumentList $tunnel, $port -WindowStyle Hidden
        }
        Start-Sleep -Seconds 5
    }
    $p = Get-ItemProperty -Path $key
    if ($p.ProxyEnable -ne 1 -or $p.ProxyServer -ne ("127.0.0.1:" + $port)) {
        Set-ItemProperty -Path $key -Name ProxyEnable -Value 1
        Set-ItemProperty -Path $key -Name ProxyServer -Value ("127.0.0.1:" + $port)
        Set-ItemProperty -Path $key -Name ProxyOverride -Value 'localhost;127.*;<local>'
    }
    Start-Sleep -Seconds 20
}
