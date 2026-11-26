# stop script on first error
$ErrorActionPreference = "Stop"

# NOTICE: The script require $Env:NUGET_REPO_LIST to have already been set
$repoList = $Env:NUGET_REPO_LIST.Split() # <name, url> tuple list
$username = $Env:NUGET_REPO_USER
$password = $Env:NUGET_REPO_PW

Write-Host "NuGet repo list: $repoList"
Write-Host "NuGet username: $username"
Write-Host "NuGet password: $password"

if ($repoList.Count -eq 0) {
    throw "NuGet repo list empty."
}

for ($i=0; $i -lt $repoList.Count; $i += 2) {
    $repoName = $repoList[$i]
    $repoUrl  = $repoList[$i+1]

    Write-Host "NuGet repo name: $repoName"
    Write-Host "NuGet repo URL: $repoUrl"

    # Add NuGet repo
    $exePath = "C:\Install\nuget.exe"
    & $exePath sources Add -Name $repoName -Source $repoUrl
    if ($LastExitCode -ne 0) {
        throw "nuget.exe sources Add failure (ExitCode: {0})" -f $LastExitCode
    }

    if ((-not $username) -or (-not $password)) {
        Write-Host "SKIPPING NuGet authentication configuration."
    } else {
        Write-Host "Configure NuGet authentication..."
        # Pass -StorePasswordInClearText to avoid "CryptographicException: Access is denied" errors on AWS
        & $exePath sources Update -Name $repoName -Username $username -Password $password -Verbosity detailed
        if ($LastExitCode -ne 0) {
            #Write-Host("nuget.exe sources Update failure (ExitCode: {0})" -f $LastExitCode)
            #sleep 1800 # sleep 30min to give time for interactive debugging
            throw "nuget.exe sources Update failure (ExitCode: {0})" -f $LastExitCode
        }

        # Gives "CryptographicException: Access is denied" errors on AWS
        $auth = "{0}:{1}" -f $username, $password
        & $exePath setapikey $auth -Source $repoName -Verbosity detailed
        if ($LastExitCode -ne 0) {
            throw "nuget.exe setapikey failure (ExitCode: {0})" -f $LastExitCode
        }

        # Store token to file to allow later authentication from HTTP clients like curl
        $sshFolder = "C:\Windows\System32\config\systemprofile\.ssh"
        if (-not (Test-Path $sshFolder -PathType Container)) {
            [void](New-Item $sshFolder -Type Directory)
        }
        Set-Content -Path "$sshFolder\artifactory_identity_token" -Value $password
    }
}

# Copy NuGet configuration to machine-wide folder
# DOC: https://learn.microsoft.com/en-us/nuget/consume-packages/configuring-nuget-behavior
$nugetConfig = "${Env:ProgramFiles(x86)}\NuGet\Config"
if (-not (Test-Path $nugetConfig -PathType Container)) {
    [void](New-Item $nugetConfig -Type Directory)
}
Copy-Item "$Env:APPDATA\NuGet\NuGet.Config" -Destination $nugetConfig


Write-Host "Installing JFrog CLI..."
$buildFolder = "C:\BuildTools"
iwr https://releases.jfrog.io/artifactory/jfrog-cli/v2-jf/[RELEASE]/jfrog-cli-windows-amd64/jf.exe -OutFile "$buildFolder\jf.exe"
& "$buildFolder\jf.exe" config add us-artifactory --url=https://us-artifactory.apps.ge-healthcare.net --user=$username --access-token=$password --interactive=false
if ($process.ExitCode -ne 0) {
    throw "JFrog CLI configuration error (ExitCode: {0})" -f $process.ExitCode
}
