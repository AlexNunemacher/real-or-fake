# Real or Fake - small file server that only this PC can reach.
# Roblox Studio reads build scripts and pictures from it, and can write files back into Studio\Export only.
# Run:  powershell -ExecutionPolicy Bypass -File serve.ps1 [-Port 8766]
# Stop: open http://localhost:8766/__stop
# http://localhost:8766/__memory answers "a b c" in MB: what Studio has taken, what this PC can still give, its free RAM. Studio itself only knows what lies in the RAM
param([string]$Root = (Resolve-Path "$PSScriptRoot\..\..").Path, [int]$Port = 8766)

$types = @{ '.png'='image/png'; '.jpg'='image/jpeg'; '.luau'='text/plain; charset=utf-8'; '.lua'='text/plain; charset=utf-8'; '.json'='application/json; charset=utf-8'; '.txt'='text/plain; charset=utf-8'; '.md'='text/plain; charset=utf-8' }
$rootFull = [IO.Path]::GetFullPath($Root).TrimEnd('\') + '\'
$export = $rootFull + 'Studio\Export\'
New-Item -ItemType Directory -Force $export | Out-Null

$l = New-Object System.Net.HttpListener
$l.Prefixes.Add("http://localhost:$Port/")
$l.Start()
"serving $rootFull on http://localhost:$Port/"
while ($l.IsListening) {
  $c = $l.GetContext()
  try {
    $rel = [Uri]::UnescapeDataString($c.Request.Url.AbsolutePath.TrimStart('/'))
    if ($rel -eq '__stop') { $c.Response.StatusCode = 200; $c.Response.Close(); break }
    if ($rel -eq '__memory') {
      $os = Get-CimInstance Win32_OperatingSystem
      $taken = (Get-Process RobloxStudioBeta -ErrorAction SilentlyContinue | Measure-Object PrivateMemorySize64 -Maximum).Maximum
      $b = [Text.Encoding]::UTF8.GetBytes(("{0} {1} {2}" -f [int]($taken / 1MB), [int]($os.FreeVirtualMemory / 1KB), [int]($os.FreePhysicalMemory / 1KB)))
      $c.Response.OutputStream.Write($b, 0, $b.Length); $c.Response.Close(); continue
    }
    $p = [IO.Path]::GetFullPath((Join-Path $rootFull $rel))
    $ext = [IO.Path]::GetExtension($p).ToLower()
    if ($c.Request.HttpMethod -eq 'POST') {
      # writing is only allowed inside Studio\Export
      if ($p.StartsWith($export) -and $types.ContainsKey($ext)) {
        New-Item -ItemType Directory -Force ([IO.Path]::GetDirectoryName($p)) | Out-Null
        $ms = New-Object IO.MemoryStream; $c.Request.InputStream.CopyTo($ms); [IO.File]::WriteAllBytes($p, $ms.ToArray())
        $b = [Text.Encoding]::UTF8.GetBytes("saved $($ms.Length) bytes")
        $c.Response.OutputStream.Write($b, 0, $b.Length)
      } else { $c.Response.StatusCode = 403 }
    }
    elseif ($p.StartsWith($rootFull) -and $types.ContainsKey($ext) -and (Test-Path $p -PathType Leaf)) {
      $b = [IO.File]::ReadAllBytes($p)
      $c.Response.ContentType = $types[$ext]
      $c.Response.Headers.Add('Cache-Control', 'no-store')
      $c.Response.ContentLength64 = $b.Length
      $c.Response.OutputStream.Write($b, 0, $b.Length)
    } else { $c.Response.StatusCode = 404 }
    $c.Response.Close()
  } catch { try { $c.Response.Abort() } catch {} }
}
$l.Stop()
