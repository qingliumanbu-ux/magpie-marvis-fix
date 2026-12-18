$ErrorActionPreference = 'SilentlyContinue'
$root = Join-Path $env:USERPROFILE '.config\magpie'
$bk   = Join-Path $root 'marvis-native-backup'
$nm   = Join-Path $root 'plugins\node_modules'
$log  = Join-Path $root 'marvis-guard.log'
$keep = 'qimei36.txt'
$files = 'beacon_napi.node','qimei.dll','beacon_sdk.dll','beacon_wrapper.dll'

function L($m) { Add-Content -LiteralPath $log -Value (((Get-Date).ToString('yyyy-MM-dd HH:mm:ss')) + '  ' + $m) -Encoding UTF8 }

if (-not (Test-Path $nm)) { exit }
if (-not (Test-Path $bk)) { New-Item -ItemType Directory -Path $bk | Out-Null; L 'created backup dir' }

$n = 0; $b = 0
foreach ($pkg in (Get-ChildItem -LiteralPath $nm -Directory | Where-Object { $_.Name -like 'magpie-marvis*' })) {
  $nat = Join-Path $pkg.FullName 'native'
  if ($pkg.Name -ne 'magpie-marvis' -and -not (Test-Path $nat)) { continue }
  if (-not (Test-Path $nat)) { New-Item -ItemType Directory -Path $nat | Out-Null; L ('mkdir ' + $nat) }
  foreach ($f in $files) {
    $d = Join-Path $nat $f
    $s = Join-Path $bk $f
    $dOk = (Test-Path $d) -and ((Get-Item $d).Length -gt 0)
    $sOk = (Test-Path $s) -and ((Get-Item $s).Length -gt 0)
    if (-not $dOk -and $sOk) { Copy-Item -LiteralPath $s -Destination $d -Force; $n++; L ('RESTORED ' + $f + ' -> ' + $pkg.Name) }
    elseif ($dOk -and -not $sOk) { Copy-Item -LiteralPath $d -Destination $s -Force; $b++; L ('BACKUP ' + $f + ' <- ' + $pkg.Name) }
  }
}

if ($n -gt 0) {
  $entry = Join-Path $nm 'magpie-marvis'
  $bun = Get-ChildItem -LiteralPath (Join-Path $env:USERPROFILE '.cache\magpie\bun') -Recurse -Filter 'magpie-bun.exe' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
  if ($bun -and (Test-Path $entry)) {
    Push-Location $entry
    $out = (& $bun.FullName -e "import {fingerprintStatus} from './src/marvis/fingerprint.mjs'; const s = fingerprintStatus(); console.log('verify ' + s.backend + ' len=' + s.qimei36Length + ' native=' + s.native + (s.error ? ' err=' + s.error : ''))" 2>&1 | Out-String).Trim()
    Pop-Location
    L $out
  }
}
foreach ($pkg in (Get-ChildItem -LiteralPath $nm -Directory | Where-Object { $_.Name -eq 'magpie-marvis' })) {
  $d = Join-Path (Join-Path $pkg.FullName 'native') $keep
  $s = Join-Path $bk $keep
  if ((Test-Path $d) -and -not (Test-Path $s)) { Copy-Item -LiteralPath $d -Destination $s -Force; L ('BACKUP ' + $keep) }
}
if ($n -gt 0 -or $b -gt 0) { L ('done restored=' + $n + ' backed=' + $b) }
