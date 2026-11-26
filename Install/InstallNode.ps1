# stop script on first error
$ErrorActionPreference = "Stop"

Write-Host "Querying latest Node.js v24 release..."
$urlBase = "https://nodejs.org/dist/latest-v24.x/"
$listing = Invoke-WebRequest -Uri $urlBase -UseBasicParsing
foreach ($line in ($listing.Content -split "`n")) {
    if ($line -match 'href="(?:[^"]*/)?(node-(v24\.\d+\.\d+)-x64\.msi)"') {
        $installerName = $Matches[1]
        $version = $Matches[2]
        break
    }
}

Write-Host "Downloading Node.js $version..."
$client = new-object System.Net.WebClient
$msiPath = "C:\Install\node-x64.msi"
$client.DownloadFile($urlBase + $installerName, $msiPath)

Write-Host "Installing Node.js (incl. npm)..."
$process = Start-Process -FilePath msiexec.exe -ArgumentList "/i", $msiPath, "/qn", "/norestart" -Wait -PassThru
if ($process.ExitCode -ne 0) {
    throw "CMake install failure (ExitCode: {0})" -f $process.ExitCode
}
# Node is added to PATH by the installer, but it's not picked up by this script.
# Therefore, also update PATH here to make npm instantly accessible.
$env:PATH += ";C:\Program Files\nodejs\"

$env:NODE_EXTRA_CA_CERTS="C:\Install\gehealthcarerootca2.crt"
[Environment]::SetEnvironmentVariable("NODE_EXTRA_CA_CERTS", "C:\Install\gehealthcarerootca2.crt", [EnvironmentVariableTarget]::Machine)

Write-Host "Installing gulp.js..."
& npm install --global gulp-cli
if ($LastExitCode -ne 0) {
    throw "gulp install failure (ExitCode: {0})" -f $LastExitCode
}
