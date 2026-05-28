param(
    [Parameter(Mandatory = $false)]
    [string]$EnvFile = ".env",

    [Parameter(Mandatory = $false)]
    [string]$ProjectId,

    [Parameter(Mandatory = $false)]
    [string]$Location,

    [Parameter(Mandatory = $false)]
    [string]$RawDataset,

    [Parameter(Mandatory = $false)]
    [string]$AnalyticsDataset,

    [Parameter(Mandatory = $false)]
    [string]$GcsMovielensPrefix,

    [Parameter(Mandatory = $false)]
    [int64]$MaximumBytesBilled = 10000000000
)

$ErrorActionPreference = "Stop"

function Import-DotEnv {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        return
    }

    Get-Content -LiteralPath $Path | ForEach-Object {
        $line = $_.Trim()
        if ($line -and -not $line.StartsWith("#")) {
            $parts = $line -split "=", 2
            if ($parts.Count -eq 2) {
                $name = $parts[0].Trim()
                $value = $parts[1].Trim().Trim('"').Trim("'")
                if ($name) {
                    Set-Item -Path "Env:$name" -Value $value
                }
            }
        }
    }
}

function Resolve-RequiredValue {
    param(
        [string]$Name,
        [string]$ExplicitValue
    )

    if (-not [string]::IsNullOrWhiteSpace($ExplicitValue)) {
        return $ExplicitValue
    }

    $envValue = [Environment]::GetEnvironmentVariable($Name)
    if (-not [string]::IsNullOrWhiteSpace($envValue)) {
        return $envValue
    }

    Write-Error "Missing required configuration: $Name. Set it in $EnvFile or pass it as a script parameter."
}

Import-DotEnv -Path $EnvFile

$ProjectId = Resolve-RequiredValue -Name "GCP_PROJECT_ID" -ExplicitValue $ProjectId
$Location = Resolve-RequiredValue -Name "BQ_LOCATION" -ExplicitValue $Location
$RawDataset = Resolve-RequiredValue -Name "BQ_RAW_DATASET" -ExplicitValue $RawDataset
$AnalyticsDataset = Resolve-RequiredValue -Name "BQ_ANALYTICS_DATASET" -ExplicitValue $AnalyticsDataset
$GcsMovielensPrefix = Resolve-RequiredValue -Name "GCS_MOVIELENS_PREFIX" -ExplicitValue $GcsMovielensPrefix

$bq = Get-Command bq -ErrorAction SilentlyContinue
if (-not $bq) {
    $cloudSdkBq = Join-Path $env:LOCALAPPDATA "Google\Cloud SDK\google-cloud-sdk\bin\bq.cmd"
    if (Test-Path -LiteralPath $cloudSdkBq) {
        $bqSource = $cloudSdkBq
    }
    else {
        Write-Error "bq was not found in PATH. Open a new PowerShell after installing Google Cloud CLI, then try again."
    }
}
else {
    $bqSource = $bq.Source
}

$sqlFiles = @(
    "sql\bigquery\00_create_datasets.sql",
    "sql\bigquery\01_external_tables.sql",
    "sql\bigquery\02_staging_tables.sql",
    "sql\bigquery\03_dimensions.sql",
    "sql\bigquery\04_facts.sql",
    "sql\bigquery\05_bi_views.sql",
    "sql\bigquery\06_quality_checks.sql"
)

foreach ($file in $sqlFiles) {
    if (-not (Test-Path -LiteralPath $file)) {
        Write-Error "SQL file not found: $file"
    }

    Write-Host "Running $file"
    $sql = Get-Content -LiteralPath $file -Encoding UTF8 -Raw
    $sql | & $bqSource `
        --project_id=$ProjectId `
        query `
        --use_legacy_sql=false `
        --location=$Location `
        --maximum_bytes_billed=$MaximumBytesBilled `
        --parameter=project_id:STRING:$ProjectId `
        --parameter=raw_dataset:STRING:$RawDataset `
        --parameter=analytics_dataset:STRING:$AnalyticsDataset `
        --parameter=location:STRING:$Location `
        --parameter=gcs_movielens_prefix:STRING:$GcsMovielensPrefix
}

Write-Host "BigQuery SQL execution finished."
