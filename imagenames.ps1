# USE THIS TO SET THE IMAGE NAMES FOR THE BUILD

param ()

if (Test-Path -Path ".\envsettings.ps1") {
    # If the file exists, run the script
    .\envsettings.ps1
}

# Remove PIPELINE_ prefix from environment variables
Get-ChildItem env: | Where-Object { $_.Name -like "PIPELINE_*" } | ForEach-Object {
    Write-Host "Removing PIPELINE_ prefix from $($_.Name)"
    $newName = $_.Name -replace "^PIPELINE_", ""
    Set-Item -Path "env:$newName" -Value $_.Value
    Remove-Item -Path "env:$($_.Name)"
}



# Define the array of environment variable names to check
$envVarsToCheck = @(
    "MSSQLINSTALL_ISO_URL",
    "MSSQLINSTALL_CU_URL",
    "MSSQLINSTALL_CUFIX_URL",
    "REGISTRY_PATH",
    "IMAGE_VERSION"
)

# Check each environment variable
foreach ($envVarName in $envVarsToCheck) {
    $envVarValue = [System.Environment]::GetEnvironmentVariable($envVarName)
    
    if ([string]::IsNullOrWhiteSpace($envVarValue)) {
        throw "Environment variable '$envVarName' is empty or not set. Rename envsettings.ps1.template to envsettings.ps1 and complete the environment variables or set them for the current environment."
    }
}

$version = $ENV:IMAGE_VERSION;
$containerregistry = $ENV:REGISTRY_PATH;

# If running in Azure Pipelines and not a tag, append commit SHA to version
# Azure Pipelines - Build.SourceBranch contains refs/tags/ or refs/heads/
if ($ENV:BUILD_SOURCEBRANCH) {
    Write-Host "Detected Azure Pipelines build. BUILD_SOURCEBRANCH: $($ENV:BUILD_SOURCEBRANCH)"
    $isTag = $ENV:BUILD_SOURCEBRANCH -like 'refs/tags/*';
    $commitSha = $ENV:BUILD_SOURCEVERSION;
    Write-Host "Is tag: $isTag, Commit SHA: $commitSha"

    # Builds that publish images (tags and commits with [push], see azure-pipelines.yml) must start
    # from the latest Microsoft base images so they do not ship an unpatched runtime.
    # Consumed by servercore2022/compose.yaml (build.pull). Set PULL_BASE_IMAGES=true to force it locally.
    $isPushBuild = $ENV:BUILD_SOURCEVERSIONMESSAGE -match '\[push\]';
    if ($isTag -or $isPushBuild) {
        $Env:PULL_BASE_IMAGES = 'true';
        Write-Host "Publishing build (tag: $isTag, [push]: $isPushBuild): base images will be pulled"
    }

    # Replace version with date_commithash format if not a tag
    if (-not $isTag -and $commitSha -and -not [string]::IsNullOrWhiteSpace($commitSha)) {
        # Get current date in yyyymmdd format
        $dateStr = Get-Date -Format "yyyyMMdd";
        # Use short commit SHA (first 7 characters)
        $shortSha = $commitSha.Substring(0, [Math]::Min(7, $commitSha.Length));
        $version = "$($dateStr)_$($shortSha)";
        Write-Host "Using date and commit SHA format for version: $($version)"
    }
    elseif ($isTag) {
        Write-Host "Tag detected - using tag as version. Version: $($version)"
    }
}

Write-Host "Environment IMAGE_VERSION: $($version)"
Write-Host "Environment REGISTRY_PATH: $($containerregistry)"

if (-not $containerregistry.EndsWith('/')) {
    # Add a slash to the end of $containerregistry
    $containerregistry = "$containerregistry/"
}

# Image names
$Env:IMG_SERVERCORE2022 = "$($containerregistry)servercore2022:$($version)";
$Env:IMG_SERVERCORE2022IIS = "$($containerregistry)servercore2022iis:$($version)";
$Env:IMG_SERVERCORE2022IISNET48 = "$($containerregistry)servercore2022iisnet48:$($version)";

$Env:IMG_SQLSERVER2022AS = "$($containerregistry)sqlserver2022as:$($version)";
$Env:IMG_SQLSERVER2022IS = "$($containerregistry)sqlserver2022is:$($version)";
$Env:IMG_SQLSERVER2022BASE = "$($containerregistry)sqlserver2022base:$($version)";
$Env:IMG_SQLSERVER2022K8S = "$($containerregistry)sqlserver2022k8s:$($version)";

$Env:IMG_SQLSERVER2019BASE = "$($containerregistry)sqlserver2019base:$($version)";
$Env:IMG_SQLSERVER2017BASE = "$($containerregistry)sqlserver2017base:$($version)";



