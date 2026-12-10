param(
  [string]$Adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
)

$ErrorActionPreference = 'Stop'
$package = 'com.example.cacao_app_prototype'
if (-not (Test-Path -LiteralPath $Adb)) { throw "ADB not found: $Adb" }
$devices = @(& $Adb devices | Where-Object { $_ -match '\sdevice$' })
if ($devices.Count -ne 1) { throw "Expected one connected Android device; found $($devices.Count)." }

& $Adb shell am force-stop $package
if ($LASTEXITCODE -ne 0) { throw 'Could not stop the app.' }
$paths = @(
  'databases/firestore.%5BDEFAULT%5D.cacao-app-9e4c8.%28default%29',
  'databases/firestore.%5BDEFAULT%5D.cacao-app-9e4c8.%28default%29-journal',
  'databases/requisition_numbering/sequence.db',
  'databases/requisition_numbering/sequence.db-journal',
  'databases/review-picker.db',
  'databases/review-picker.db-journal'
)
& $Adb shell run-as $package rm -f @paths
if ($LASTEXITCODE -ne 0) { throw 'Could not clear app databases.' }
$left = @(& $Adb shell run-as $package ls databases databases/requisition_numbering 2>&1)
if ($LASTEXITCODE -ne 0) { throw 'Could not verify app databases.' }
foreach ($path in $paths) {
  if ($left -match [regex]::Escape([IO.Path]::GetFileName($path))) {
    throw "Local database remains: $path"
  }
}
Write-Output 'Local Firestore cache, numbering, and review drafts cleared; sign-in preferences retained.'
