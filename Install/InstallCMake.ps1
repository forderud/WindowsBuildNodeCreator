# stop script on first error
$ErrorActionPreference = "Stop"

Write-Host "Querying latest CMake for Windows release..."
$release = Invoke-RestMethod -Uri "https://api.github.com/repos/Kitware/CMake/releases/latest"
$asset = $release.assets | Where-Object { $_.name -match '^cmake-.*-windows-x86_64\.msi$' } | Select-Object -First 1
if (-not $asset) {
    throw "Could not find a 64-bit CMake installer in release '$($release.tag_name)'."
}
Write-Host "Latest release: $($release.tag_name) ($($asset.name))"

Write-Host "Downloading CMake..."
$client = new-object System.Net.WebClient
$msiPath = "C:\Install\cmake-windows-x86_64.msi"
$client.DownloadFile($asset.browser_download_url, $msiPath)

Write-Host "Installing CMake..."
$process = Start-Process -FilePath msiexec.exe -ArgumentList "/i", $msiPath, "/qn", "/norestart" -Wait -PassThru
if ($process.ExitCode -ne 0) {
    throw "CMake install failure (ExitCode: {0})" -f $process.ExitCode
}
