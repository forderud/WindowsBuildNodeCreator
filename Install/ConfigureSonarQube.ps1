# stop script on first error
$ErrorActionPreference = "Stop"

# Configure SonarQube CLI
# Expect user token in $env:SONARQUBE_CLI_TOKEN
$env:SONARQUBE_CLI_TOKEN | & "sonar.exe" auth login --with-token --server https://sonar.apps.ge-healthcare.net
if ($LastExitCode -ne 0) {
    throw "sonar login failure (ExitCode: {0})" -f $LastExitCode
}
