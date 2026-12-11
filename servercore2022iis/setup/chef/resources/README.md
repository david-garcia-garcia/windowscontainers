# IISChef package

`iischef.cmdlet-1.0.30.zip` is the IISChef PowerShell module installed by `../setup.ps1`.
`setup.ps1` verifies its SHA256 before extracting it.

## Origin

- Version reported by `Invoke-IISChefVersion`: `1.0.30`.
- Extracted from the published image `windowscontainers/servercore2022iisnet48:v1.0.24`
  (`C:\Program Files\WindowsPowerShell\Modules\iischef`, files built on 2025-11-21).
  That image was built when the upstream AppVeyor artifact URL still worked.
- SHA256: `E638A412CB2BE94C40287F0568F44649DAE1797D165D4A306B55BB2C08DF5E1F`.
- The assembly is `iischef.dll` and exposes the cmdlets used by the entrypoint and cron scripts:
  `Invoke-IISChefSetupCcs`, `Invoke-IISChefSyncCertsToSite`, `Invoke-IISChefPoolEnvUpsert`,
  `Invoke-IISChefSetupAcmeChallenge` and `Invoke-IISChefGetCert`.

## Why it is stored here

The previous download (`ci.appveyor.com/.../artifacts/iischef.cmdlet.zip?branch=1.x`) returns 404 and
broke the `servercore2022iis` build.

## Not compatible

The AppVeyor/Bitbucket builds `1.x` (1.41) and `2.x` of the internal IISChef repository produce `chef.dll`
with `ChefApp*` cmdlets and do **not** contain the `Invoke-IISChef*` cmdlets used here.
Only the `iischef.dll` line (GitHub `david-garcia-garcia/iischef`, Bitbucket `3.x`) does.
