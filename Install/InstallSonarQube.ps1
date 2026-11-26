# stop script on first error
$ErrorActionPreference = "Stop"

Write-Host "Installing SonarQube CLI..."
# Install to %LOCALAPPDATA%\sonarqube-cli\bin\sonar.exe and add to PATH
irm https://raw.githubusercontent.com/SonarSource/sonarqube-cli/refs/heads/master/user-scripts/install.ps1 | iex

# Also make SonarQube accessible for other users (including. "System" account)
$machinePath = [Environment]::GetEnvironmentVariable("Path", [EnvironmentVariableTarget]::Machine)
$machinePath += ";$Env:LOCALAPPDATA\sonarqube-cli\bin"
[Environment]::SetEnvironmentVariable("Path", $machinePath, [EnvironmentVariableTarget]::Machine)

# Configure GEHC certificate for network access
$gehcCert = "C:\Install\gehealthcarerootca1.crt"
[Environment]::SetEnvironmentVariable("SONAR_CA_CERT", $gehcCert, [EnvironmentVariableTarget]::Machine)


Write-Host "Installing latest SonarScanner for .NET Framework..."
# Query latest release
$release = Invoke-RestMethod -Uri "https://api.github.com/repos/SonarSource/sonar-scanner-msbuild/releases/latest"
# Find the .NET Framework ZIP asset
$asset = $release.assets | Where-Object {$_.name -like "*net-framework.zip"} | Select-Object -First 1
if (-not $asset) {
    throw "Unable to locate SonarScanner .NET Framework ZIP asset in latest release."
}
Write-Host "Latest release: $($release.tag_name) ($($asset.name))"

# Download release
$scannerZip = "C:\Install\$($asset.name)"
Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $scannerZip

# Extract ZIP
$installDir = "C:\BuildTools\SonarScannerMSBuild"
[void](New-Item $installDir -Type Directory)
Expand-Archive -Path $scannerZip -DestinationPath $installDir -Force

$machinePath = [Environment]::GetEnvironmentVariable("Path", [EnvironmentVariableTarget]::Machine)
$machinePath += ";$installDir"
[Environment]::SetEnvironmentVariable("Path", $machinePath, [EnvironmentVariableTarget]::Machine)
