$global:ErrorActionPreference = 'Stop';

Write-Host "`n---------------------------------------"
Write-Host " Installing IISChef from the bundled package"
Write-Host "-----------------------------------------`n"

# The package is versioned in this repository (setup\chef\resources) so the build
# does not depend on external hosting (AppVeyor artifacts return 404).
# To upgrade: replace the zip, update the file name and the hash below.
$package = Join-Path $PSScriptRoot "resources\iischef.cmdlet-1.41.zip";
$expectedHash = "69FCCBA9935A18A303683B600C1BE70E77283C3E5B1B762AA54A7B186D3B26FB";

$actualHash = (Get-FileHash -Path $package -Algorithm SHA256).Hash;
if ($actualHash -ne $expectedHash) {
    throw "IISChef package hash mismatch. Expected $expectedHash but got $actualHash";
}

$destination = "$($Env:ProgramFiles)\WindowsPowerShell\Modules\iischef";
7z x "$package" -o"$destination" -y;
if ($LASTEXITCODE -ne 0) { throw "IISChef extraction failed with exit code $LASTEXITCODE" }

Import-Module "$($Env:ProgramFiles)\WindowsPowerShell\Modules\iischef\chef.dll";

Get-ChildItem -Path $env:TEMP, 'C:\Windows\Temp' -Recurse | Remove-Item -Force -Recurse;

Write-Host "`n---------------------------------------"
Write-Host " Deploying certificate renewal Shceduled Task"
Write-Host "-----------------------------------------`n"

Register-ScheduledTask -Xml (Get-Content "c:\setup\cron\RenewCertificates.xml" -Raw) -TaskName "RenewCertificates";