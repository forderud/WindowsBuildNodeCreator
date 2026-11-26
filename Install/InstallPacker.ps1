# stop script on first error
$ErrorActionPreference = "Stop"

Write-Host "Querying latest Packer release..."
# HashiCorp's checkpoint API reports the current stable version.
$check = Invoke-RestMethod -Uri "https://checkpoint-api.hashicorp.com/v1/check/packer"
$version = $check.current_version
if (-not $version) {
    throw "Could not determine the latest Packer version from the HashiCorp checkpoint API."
}
Write-Host "Latest Packer version: $version"

Write-Host "Downloading Packer..."
$zipPath = "C:\Install\packer.zip"
$client = new-object System.Net.WebClient
$client.DownloadFile("https://releases.hashicorp.com/packer/$version/packer_${version}_windows_amd64.zip", $zipPath)

Write-Host "Unzipping Packer..."
Expand-Archive -Path $zipPath -DestinationPath C:\Install

Write-Host "Copying Packer.exe to BuildTools folder..."
$buildFolder = "C:\BuildTools"
if (-not (Test-Path $buildFolder -PathType Container)) {
    [void](New-Item $buildFolder -Type Directory)
}
Copy-Item "C:\Install\packer.exe" -Destination $buildFolder

$machinePath = [Environment]::GetEnvironmentVariable("Path", [EnvironmentVariableTarget]::Machine)
if ($machinePath -like "*$buildFolder*") {
    # already in PATH
} else {
    Write-Host "Adding BuildTools to machine-wide PATH..."
    $machinePath += ";$buildFolder"
    [Environment]::SetEnvironmentVariable("Path", $machinePath, [EnvironmentVariableTarget]::Machine)
}
