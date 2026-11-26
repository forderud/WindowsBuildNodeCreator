# stop script on first error
$ErrorActionPreference = "Stop"

Write-Host "Querying latest Python release..."
# Use the python.org downloads API and filter to published, non-pre-release versions only.
$releases = Invoke-RestMethod -Uri "https://www.python.org/api/v2/downloads/release/?is_published=true&pre_release=false"
$pyVersions = $releases |
    ForEach-Object { if ($_.name -match 'Python\s+(\d+\.\d+\.\d+)$') { [version]$Matches[1] } } |
    Sort-Object -Unique -Descending
if (-not $pyVersions) {
    throw "Could not determine the latest released Python version from python.org."
}
$pyVersion = $pyVersions[0].ToString()
$pyInstallDir = "C:\Program Files\Python$($pyVersions[0].Major)$($pyVersions[0].Minor)"
Write-Host "Latest Python release: $pyVersion (install dir: $pyInstallDir)"

Write-Host "Downloading Python..."
$client = new-object System.Net.WebClient
$exePath = "C:\Install\python-amd64.exe"
$client.DownloadFile("https://www.python.org/ftp/python/$pyVersion/python-$pyVersion-amd64.exe", $exePath)

Write-Host "Installing Python..."
$process = Start-Process -FilePath $exePath -ArgumentList "/quiet", "InstallAllUsers=1" -Wait -PassThru
if ($process.ExitCode -ne 0) {
    throw "Python installation failure (ExitCode: {0})" -f $process.ExitCode
}

Write-Host "Enable truststore feature for GEHC CA usage..."
# Doc: https://pip.pypa.io/en/stable/topics/https-certificates/
& "$pyInstallDir\Scripts\pip.exe" config set global.use-feature truststore
if ($LastExitCode -ne 0) {
    throw "pip truststore failure (ExitCode: {0})" -f $LastExitCode
}

Write-Host "Installing python packages..."
# Packages required for Box download: truststore requests cryptography pyjwt
# Packages required for AppAPI: comtypes numpy matplotlib pywin32
# Package required for C++ python bindings: pybind11
# Package required for PDF documentation: markdown-pdf
& "$pyInstallDir\Scripts\pip.exe" install truststore requests cryptography pyjwt comtypes numpy matplotlib pywin32 pybind11 markdown-pdf conan
if ($LastExitCode -ne 0) {
    throw "pip install failure (ExitCode: {0})" -f $LastExitCode
}
