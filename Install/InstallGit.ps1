# stop script on first error
$ErrorActionPreference = "Stop"

Write-Host "Querying latest Git for Windows release..."
$release = Invoke-RestMethod -Uri "https://api.github.com/repos/git-for-windows/git/releases/latest"
$asset = $release.assets | Where-Object { $_.name -match '^Git-.*-64-bit\.exe$' } | Select-Object -First 1
if (-not $asset) {
    throw "Could not find a 64-bit Git for Windows installer in release '$($release.tag_name)'."
}
Write-Host "Latest release: $($release.tag_name) ($($asset.name))"

Write-Host "Downloading Git..."
$client = new-object System.Net.WebClient
$exePath = "C:\Install\Git-64-bit.exe"
$client.DownloadFile($asset.browser_download_url, $exePath)

Write-Host "Installing Git..."
$process = Start-Process -FilePath $exePath -ArgumentList "/silent" -Wait -PassThru
if ($process.ExitCode -ne 0) {
    throw "Git install failure (ExitCode: {0})" -f $process.ExitCode
}

Write-Host "Configure Git for SYSTEM account..."
$gitCfgFile = "C:\Install\.gitconfig"
Copy-Item $gitCfgFile -Destination "C:\Windows\System32\config\systemprofile"

Write-Host "Configure Git for current account..."
$userprofile = [Environment]::GetEnvironmentVariable("USERPROFILE")
Copy-Item $gitCfgFile -Destination $userprofile
