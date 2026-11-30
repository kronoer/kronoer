# Renders bento.html into bento-light.png and bento-dark.png, next to the
# README's other pictures in .github/assets, with Edge or Chrome headless.
# Run it as `just bento`. It needs the internet for the Caudex and Roboto
# fonts from Google Fonts.

$ErrorActionPreference = 'Stop'

$browser = @(
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
  "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $browser) { throw 'Edge or Chrome is needed to render the bento grid.' }

$page = (Resolve-Path "$PSScriptRoot\bento.html").Path
$url = 'file:///' + ($page -replace '\\', '/')
$out = (Resolve-Path "$PSScriptRoot\..").Path
# Its own profile, so an open browser window does not take the job over.
$profileDir = Join-Path ([IO.Path]::GetTempPath()) 'kronoer-bento-render'

foreach ($theme in 'light', 'dark') {
  $png = Join-Path $out "bento-$theme.png"
  Remove-Item $png -ErrorAction SilentlyContinue
  # The browser logs to stderr even when all is well, so its output is left
  # out and only the picture tells whether it worked.
  Start-Process -FilePath $browser -Wait -WindowStyle Hidden -ArgumentList @(
    '--headless=new', '--disable-gpu', '--hide-scrollbars',
    "--user-data-dir=`"$profileDir`"",
    '--force-device-scale-factor=2', '--window-size=1280,1020',
    '--virtual-time-budget=10000',
    "--screenshot=`"$png`"", "`"$url`?theme=$theme`""
  )
  if (-not (Test-Path $png)) { throw "No $png was made." }
  Write-Output "Rendered $png"
}
