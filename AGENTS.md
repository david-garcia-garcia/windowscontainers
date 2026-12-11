# AGENTS.md

Imágenes Docker de Windows Server Core 2022 (IIS y SQL Server) para producción, sobre todo en AKS/K8S. No oficiales. Todo es PowerShell. Las imágenes con binarios de SQL Server no se pueden publicar (EULA): se construyen y se suben a un registro privado.

## Jerarquía de imágenes

```
servercore2022 ─┬─ servercore2022iis ── servercore2022iisnet48
                └─ sqlserver2019base / sqlserver2022base ─┬─ sqlserver2022k8s
                                                          ├─ sqlserver2022as
                                                          └─ sqlserver2022is
```

Cada directorio tiene `dockerfile`, `compose*.yaml`, `readme.md`, `setup/` y `tests/`. Los `dockerfile` reciben la imagen padre con `ARG IMG_*` y `FROM ${IMG_*}`.

## Dónde mirar (documentación detallada)

Este fichero es un resumen. Antes de modificar una imagen, lee su `readme.md`: contiene las tablas de variables y los ejemplos completos.

| Imagen | Documentación |
|---|---|
| `servercore2022` | [servercore2022/readme.md](servercore2022/readme.md): variables `SBS_*`, entrypoint, CmdMode, LogMonitor, apagado en K8S |
| `servercore2022iis` | [servercore2022iis/readme.md](servercore2022iis/readme.md): IIS, certificados (CCS), administración remota |
| `servercore2022iisnet48` | [servercore2022iisnet48/readme.md](servercore2022iisnet48/readme.md): ASP.NET 4.8 y New Relic APM |
| `sqlserver2019base` | [sqlserver2019base/readme.md](sqlserver2019base/readme.md) |
| `sqlserver2022base` | [sqlserver2022base/readme.md](sqlserver2022base/readme.md) |
| `sqlserver2022k8s` | [sqlserver2022k8s/readme.md](sqlserver2022k8s/readme.md): variables `MSSQL_*`, ciclos de vida, backups y jobs |
| `sqlserver2022as` | [sqlserver2022as/readme.md](sqlserver2022as/readme.md) |
| `sqlserver2022is` | [sqlserver2022is/readme.md](sqlserver2022is/readme.md) |

El [README.md](README.md) de la raíz resume el repo, el build y las variables de Azure Pipelines.

## Estructura de `setup/`

Cada subcarpeta de `setup/<capa>/` tiene `setup.ps1` y `assets/`. El dockerfile las aplica por capas: copia a `C:\setup`, hace `xcopy` de `assets` a `C:\`, ejecuta `setup.ps1` y borra `C:\setup`. Los scripts de arranque se añaden en `assets/entrypoint/{init,refreshenv,shutdown}/`.

IISChef (`servercore2022iis/setup/chef/`) no se descarga en el build: el módulo va como zip en `resources/`, y `setup.ps1` comprueba su SHA256 antes de instalarlo. Para actualizarlo, sustituye el zip y cambia el nombre y el hash en `setup.ps1`. Los scripts del entrypoint usan los cmdlets `Invoke-IISChef*`, que solo existen en el módulo `iischef.dll`; las compilaciones `chef.dll` (`ChefApp*`) no son compatibles. Detalle y origen en `resources/README.md`.

## Entrypoint (`servercore2022`)

- Arranque: `LogMonitor → powershell entrypoint.ps1`. Hace `SbsPrepareEnv`, ejecuta `init/`, crea `C:\ready` y entra en un bucle que cada 8 s detecta cambios de configuración y lanza `refreshenv/`.
- Los scripts de `init/` se ejecutan de forma recursiva y ordenados **por nombre de fichero**, no por ruta. Usa prefijo numérico (`0100_…`). Dos scripts con el mismo nombre en carpetas distintas tienen orden indefinido.
- `refreshenv/` no se ejecuta en el arranque inicial, solo cuando cambia la configuración.
- `shutdown.ps1` **no es recursivo** (a diferencia de init). Los scripts de `shutdown/` en subcarpetas no se ejecutan. Comportamiento observado en el código; no confirmado con test.
- En Docker el apagado se captura con `SetConsoleCtrlHandler`. En K8S se espera un hook `preStop` que llame a `c:\entrypoint\shutdown.ps1`.
- CmdMode (`entrypoint.cmd`): sin bucle de servicio, sin hot reload y sin listeners de apagado. Requiere comando y `SBS_INITASYNC=false`. En K8S exige el hook `preStop`.
- Variables de configuración: prefijo `SBS_` (comunes) y `MSSQL_` (SQL). Tabla completa en `servercore2022/readme.md` y `sqlserver2022k8s/readme.md`.

## Módulo `Sbs`

`servercore2022/setup/base/assets/Program Files/WindowsPowerShell/Modules/Sbs/Functions/`. Una función por fichero, y el fichero se llama igual que la función (`SbsWriteHost.ps1`). `Sbs.psm1` los carga todos. Para depurar en local: `. .\importfunctions.ps1` (repetir tras cada cambio).

## Build y tests

Requiere Docker en modo contenedores Windows y `envsettings.ps1`, copiado de `envsettings.ps1.template`, o las variables de entorno equivalentes. `imagenames.ps1` falla si faltan `MSSQLINSTALL_*`, `REGISTRY_PATH` o `IMAGE_VERSION`.

```powershell
.\buildall.ps1 -Images "^servercore2022$"           # construir una imagen (y sus dependencias)
.\buildall.ps1 -Images "^servercore2022$" -Test     # construir + Pester
.\buildall.ps1 -Images "^servercore2022$" -Push     # construir + subir
```

- `-Images` es una expresión regular sobre el nombre.
- Tests en `<imagen>/tests/*.Tests.ps1` (Pester), con un `compose-*.yaml` por escenario. Helpers (`WaitForLog`, etc.) en `bootstraptest.ps1`.
- Los tests usan la red Docker `container_default` (172.18.8.0/24).

## CI (`azure-pipelines.yml`)

- En el mensaje de commit: `[notest]` salta los tests, `[push]` sube las imágenes, `[composenocache]` construye con `--no-cache`.
- Los tags de git se publican automáticamente. En ramas, el tag de imagen es `fecha_sha7`.
- `IMAGES_TO_BUILD` solo activa `servercore2022` y `servercore2022iis`. El resto de jobs está definido pero no se ejecuta.

## Reglas al modificar

1. Un cambio de comportamiento va con su test Pester y, si hace falta, un `compose-*.yaml` nuevo.
2. Actualiza el `readme.md` de la imagen afectada (tablas de variables incluidas).
3. Al añadir una imagen, toca `buildall.ps1` (`$ImageConfigs`), `imagenames.ps1` y `azure-pipelines.yml`.
4. No pongas URLs de registro, SAS ni credenciales en el repo. Van por variables de entorno.
5. Las variables `*_PROTECT` se cifran con DPAPI a nivel de máquina. No protege frente a otros procesos del contenedor.

## Puntos conocidos (no son regresiones)

- `buildall.ps1` define `sqlserver2017base` pero no existe ese directorio. Su `ImageEnvVar` apunta a `IMG_SQLSERVER2019BASE`.
- `servercore2022/readme.md` cita 7zip 23.1.0 y el `dockerfile` instala 25.1.0.
- `servercore2022iisnet48` no está en `IMAGES_TO_BUILD`. Solo se construye dentro del job de IIS.
