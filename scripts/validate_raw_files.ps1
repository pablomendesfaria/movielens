param(
    [Parameter(Mandatory = $false)]
    [string]$Root = ".\data\raw"
)

$ErrorActionPreference = "Stop"

$expectedHeaders = [ordered]@{
    "movies.csv" = "movieId,title,genres"
    "user_rating_history.csv" = "userId,movieId,rating,tstamp"
    "ratings_for_additional_users.csv" = "userId,movieId,rating,tstamp"
    "belief_data.csv" = "userId,movieId,isSeen,watchDate,userElicitRating,userPredictRating,userCertainty,tstamp,movie_idx,source,systemPredictRating"
    "movie_elicitation_set.csv" = "movieId,month_idx,source,tstamp"
    "user_recommendation_history.csv" = "userId,tstamp,movieId,predictedRating"
}

$resolvedRoot = Resolve-Path -LiteralPath $Root -ErrorAction SilentlyContinue
if (-not $resolvedRoot) {
    Write-Error "Raw data folder not found: $Root"
}

$hasError = $false
$results = @()

foreach ($fileName in $expectedHeaders.Keys) {
    $path = Join-Path $resolvedRoot.Path $fileName
    if (-not (Test-Path -LiteralPath $path)) {
        Write-Warning "Missing required file: $fileName"
        $hasError = $true
        continue
    }

    $item = Get-Item -LiteralPath $path
    $header = Get-Content -LiteralPath $path -TotalCount 1
    $normalizedHeader = $header -replace '"', ''
    $headerMatches = $normalizedHeader -eq $expectedHeaders[$fileName]
    $rowCount = (Get-Content -LiteralPath $path | Measure-Object -Line).Lines
    $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash

    if (-not $headerMatches) {
        Write-Warning "Unexpected header in $fileName. Expected '$($expectedHeaders[$fileName])', got '$normalizedHeader'"
        $hasError = $true
    }

    if ($rowCount -lt 2) {
        Write-Warning "File has no data rows: $fileName"
        $hasError = $true
    }

    $results += [PSCustomObject]@{
        File = $fileName
        Bytes = $item.Length
        RowsIncludingHeader = $rowCount
        HeaderOk = $headerMatches
        Sha256 = $hash
    }
}

$results | Format-Table -AutoSize

if ($hasError) {
    Write-Error "Raw file validation failed."
    exit 1
}

Write-Host "Raw file validation passed."
