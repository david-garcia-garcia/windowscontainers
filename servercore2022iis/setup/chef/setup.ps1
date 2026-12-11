$global:ErrorActionPreference = 'Stop';

Write-Host "`n---------------------------------------"
Write-Host " Downloading and installing IISChef"
Write-Host "-----------------------------------------`n"

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; 

$download = [System.IO.Path]::GetTempFileName();
# Pinned GitHub release (target branch 1.x). The previous AppVeyor artifact URL
# (ci.appveyor.com/.../artifacts/iischef.cmdlet.zip?branch=1.x) now returns 404.
$url = "https://github.com/david-garcia-garcia/iischef/releases/download/1.0/iischef.cmdlet.zip";
(New-Object Net.WebClient).DownloadFile($url, $download);

$destination = "$($Env:ProgramFiles)\WindowsPowerShell\Modules\iischef";
7z x "$download" -o"$destination" -y;
Remove-Item $download -Force;

Import-Module "$($Env:ProgramFiles)\WindowsPowerShell\Modules\iischef\iischef.dll";

Get-ChildItem -Path $env:TEMP, 'C:\Windows\Temp' -Recurse | Remove-Item -Force -Recurse;

Write-Host "`n---------------------------------------"
Write-Host " Deploying certificate renewal Shceduled Task"
Write-Host "-----------------------------------------`n"

Register-ScheduledTask -Xml (Get-Content "c:\setup\cron\RenewCertificates.xml" -Raw) -TaskName "RenewCertificates";