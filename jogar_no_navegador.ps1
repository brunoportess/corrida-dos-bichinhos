param(
    [int]$Port = 8080,
    [switch]$NoBrowser
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$webDir = Join-Path $scriptDir "web"

if (-not (Test-Path (Join-Path $webDir "index.html"))) {
    Write-Host "ERRO: web\index.html nao encontrado! Exporte o preset Web no Godot primeiro." -ForegroundColor Red
    exit 1
}

# Detect best LAN IPv4 address for TV Samsung BU8000 / mobile on the same Wi-Fi
$lanIp = "127.0.0.1"
try {
    $allIps = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object {
            $_.IPAddress -notlike "127.*" -and
            $_.IPAddress -notlike "169.254.*" -and
            $_.InterfaceAlias -notlike "*Loopback*" -and
            $_.InterfaceAlias -notlike "*vEthernet*" -and
            $_.InterfaceAlias -notlike "*Virtual*" -and
            $_.InterfaceAlias -notlike "*Hyper-V*" -and
            $_.InterfaceAlias -notlike "*VMware*" -and
            $_.InterfaceAlias -notlike "*WSL*"
        }
    $preferred = $allIps | Where-Object { $_.InterfaceAlias -match "Wi-Fi|WiFi|Ethernet|Wireless" }
    if ($preferred) {
        $lanIp = ($preferred | Select-Object -First 1).IPAddress
    } elseif ($allIps) {
        $lanIp = ($allIps | Select-Object -First 1).IPAddress
    }
} catch { }

Write-Host ""
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host "  Corrida dos Bichinhos - Servidor Local Web" -ForegroundColor Yellow
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "  No PC:                     http://localhost:$Port" -ForegroundColor Green
Write-Host "  Na TV Samsung BU8000" -ForegroundColor Green
Write-Host "  ou celular (mesmo Wi-Fi):  http://${lanIp}:$Port" -ForegroundColor Yellow
Write-Host ""
Write-Host "  Pressione Ctrl+C para parar o servidor." -ForegroundColor Gray
Write-Host ""

if (-not $NoBrowser) {
    Start-Process "http://localhost:$Port" | Out-Null
}

# Use Python http.server only if a real Python binary (not the WindowsApps stub) is installed.
$python = Get-Command python -ErrorAction SilentlyContinue
if ($python -and $python.Source -notmatch "WindowsApps") {
    $pyCode = @"
import http.server, socketserver, mimetypes, os, sys
os.chdir(sys.argv[1])
port = int(sys.argv[2])
mimetypes.add_type('application/wasm', '.wasm')
mimetypes.add_type('application/javascript', '.js')
mimetypes.add_type('application/octet-stream', '.pck')
mimetypes.add_type('application/json', '.json')
class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header('Cache-Control', 'no-cache')
        super().end_headers()
socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(('0.0.0.0', port), QuietHandler) as httpd:
    httpd.serve_forever()
"@
    & $python.Source -c $pyCode $webDir $Port
    exit $LASTEXITCODE
}

# Pure PowerShell TcpListener fallback (also zero admin rights required!).
$mimeMap = @{
    ".html" = "text/html; charset=utf-8"
    ".htm"  = "text/html; charset=utf-8"
    ".js"   = "application/javascript; charset=utf-8"
    ".mjs"  = "application/javascript; charset=utf-8"
    ".wasm" = "application/wasm"
    ".pck"  = "application/octet-stream"
    ".png"  = "image/png"
    ".jpg"  = "image/jpeg"
    ".jpeg" = "image/jpeg"
    ".svg"  = "image/svg+xml"
    ".ico"  = "image/x-icon"
    ".json" = "application/json; charset=utf-8"
    ".css"  = "text/css; charset=utf-8"
    ".webmanifest" = "application/manifest+json; charset=utf-8"
}

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Any, $Port)
$listener.Start()
$webRootFull = [System.IO.Path]::GetFullPath($webDir)

try {
    while ($true) {
        $client = $listener.AcceptTcpClient()
        try {
            $stream = $client.GetStream()
            $stream.ReadTimeout = 5000
            $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
            $reqLine = $reader.ReadLine()
            while ($true) {
                $hdr = $reader.ReadLine()
                if ([string]::IsNullOrEmpty($hdr)) { break }
            }
            if ([string]::IsNullOrEmpty($reqLine)) {
                $client.Close()
                continue
            }
            $parts = $reqLine.Split(" ")
            $method = if ($parts.Length -ge 1) { $parts[0].ToUpperInvariant() } else { "GET" }
            $rawPath = if ($parts.Length -ge 2) { $parts[1] } else { "/" }
            $urlPath = ($rawPath -split "\?")[0]
            $urlPath = [System.Uri]::UnescapeDataString($urlPath)
            if ($urlPath -eq "/" -or [string]::IsNullOrEmpty($urlPath)) { $urlPath = "/index.html" }
            $rel = $urlPath.TrimStart("/").Replace("/", [System.IO.Path]::DirectorySeparatorChar)
            $fullPath = [System.IO.Path]::GetFullPath((Join-Path $webRootFull $rel))

            if (-not $fullPath.StartsWith($webRootFull) -or -not (Test-Path $fullPath -PathType Leaf)) {
                $body = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found")
                $header = "HTTP/1.1 404 Not Found`r`nContent-Type: text/plain`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n"
                $hb = [System.Text.Encoding]::ASCII.GetBytes($header)
                $stream.Write($hb, 0, $hb.Length)
                if ($method -ne "HEAD") { $stream.Write($body, 0, $body.Length) }
            } else {
                $ext = [System.IO.Path]::GetExtension($fullPath).ToLowerInvariant()
                $ct = if ($mimeMap.ContainsKey($ext)) { $mimeMap[$ext] } else { "application/octet-stream" }
                $len = (Get-Item $fullPath).Length
                $header = "HTTP/1.1 200 OK`r`nContent-Type: $ct`r`nContent-Length: $len`r`nCache-Control: no-cache`r`nConnection: close`r`n`r`n"
                $hb = [System.Text.Encoding]::ASCII.GetBytes($header)
                $stream.Write($hb, 0, $hb.Length)
                if ($method -ne "HEAD") {
                    $bytes = [System.IO.File]::ReadAllBytes($fullPath)
                    $stream.Write($bytes, 0, $bytes.Length)
                }
            }
            $stream.Flush()
        } catch {
            # Ignore client disconnects
        } finally {
            $client.Close()
        }
    }
} finally {
    $listener.Stop()
}
