param(
    [string]$Executable = (Join-Path $PSScriptRoot '../bin/Release/SOSD.exe'),
    [string]$Dataset = (Join-Path $PSScriptRoot '../data/books_200M_uint32'),
    [string]$OutputDirectory = (Join-Path $PSScriptRoot '../results/reproduced'),
    [int]$Repetitions = 5,
    [int[]]$QueriesPerKind = @(100, 1000, 10000),
    [int[]]$BlockSizes = @(1024, 4096, 16384, 65536)
)

$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSHOME 'Modules/Microsoft.PowerShell.Utility/Microsoft.PowerShell.Utility.psd1')
$invariant = [Globalization.CultureInfo]::InvariantCulture
if ($Repetitions -lt 1) { throw 'Repetitions must be positive.' }
$Executable = (Resolve-Path -LiteralPath $Executable).Path
$Dataset = (Resolve-Path -LiteralPath $Dataset).Path
New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path

$datasetFile = Get-Item -LiteralPath $Dataset
$checksum = (Get-FileHash -LiteralPath $Dataset -Algorithm MD5).Hash.ToLowerInvariant()
if ($datasetFile.Length -ne 800000008 -or $checksum -ne '9f3e578671e5c0348cdddc9c68946770') {
    throw 'The input must be the official books_200M_uint32 file.'
}
# Reading the entire file for MD5 also fills the Windows file cache.
$configuration = [ordered]@{
    measured_at = (Get-Date).ToString('o')
    dataset_name = $datasetFile.Name
    dataset_bytes = $datasetFile.Length
    dataset_md5 = $checksum
    repetitions = $Repetitions
    queries_per_kind = $QueriesPerKind
    block_sizes = $BlockSizes
    cache_condition = 'whole-file checksum read followed by method warmups'
    representative = 'run with median total_ms, retaining all stage times from that run'
    executable_sha256 = (Get-FileHash -LiteralPath $Executable -Algorithm SHA256).Hash.ToLowerInvariant()
}
$configuration | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'configuration.json') -Encoding UTF8

function Invoke-Measurement($Method, $BlockSize, $Count, $Round) {
    $arguments = @('bench', $Dataset, $Method)
    if ($Method -eq 'block') { $arguments += [string]$BlockSize }
    $arguments += [string]$Count
    $lines = & $Executable @arguments
    if ($LASTEXITCODE -ne 0) { throw "Benchmark failed: $Method B=$BlockSize Q=$Count" }
    $metrics = @{}
    foreach ($line in $lines) {
        if ($line -match '^([a-z_]+)=([0-9.eE+-]+)$') {
            $metrics[$matches[1]] = [double]::Parse($matches[2], $invariant)
        }
    }
    foreach ($key in @('build_ms', 'hit_ms', 'miss_ms', 'total_ms', 'peak_process_commit_bytes', 'hit_queries', 'miss_queries', 'in_range_miss_queries')) {
        if (!$metrics.ContainsKey($key)) { throw "Missing metric: $key" }
    }
    if ($metrics.hit_queries -ne $Count -or $metrics.miss_queries -ne $Count -or $metrics.in_range_miss_queries -ne $Count) {
        throw 'Unexpected query composition.'
    }
    if ($metrics.peak_process_commit_bytes -le 0 -or $metrics.peak_process_commit_bytes -gt 512000000) {
        throw 'Peak committed memory is outside the permitted limit.'
    }
    $row = [pscustomobject][ordered]@{
        method = $Method
        block_size = $BlockSize
        queries_per_kind = $Count
        total_queries = 2 * $Count
        round = $Round
        build_ms = $metrics.build_ms
        hit_ms = $metrics.hit_ms
        miss_ms = $metrics.miss_ms
        total_ms = $metrics.total_ms
        peak_process_commit_bytes = [long]$metrics.peak_process_commit_bytes
    }
    $row | ConvertTo-Json -Compress | Add-Content -LiteralPath (Join-Path $OutputDirectory 'runs.jsonl') -Encoding UTF8
    return $row
}

$methods = @([pscustomobject]@{Method='binary'; BlockSize=0})
foreach ($size in $BlockSizes) {
    if ($size -lt 1) { throw 'Block sizes must be positive.' }
    $methods += [pscustomobject]@{Method='block'; BlockSize=$size}
}
$rawPath = Join-Path $OutputDirectory 'runs.jsonl'
Set-Content -LiteralPath $rawPath -Value '' -Encoding UTF8
foreach ($method in $methods) {
    Invoke-Measurement $method.Method $method.BlockSize 1000 0 | Out-Null
}
# Warmup records are retained separately and excluded from reported statistics.
Move-Item -LiteralPath $rawPath -Destination (Join-Path $OutputDirectory 'warmups.jsonl') -Force
Set-Content -LiteralPath $rawPath -Value '' -Encoding UTF8

$rows = @()
foreach ($count in $QueriesPerKind) {
    if ($count -lt 1) { throw 'Query counts must be positive.' }
    for ($round = 1; $round -le $Repetitions; $round++) {
        for ($offset = 0; $offset -lt $methods.Count; $offset++) {
            $method = $methods[($round - 1 + $offset) % $methods.Count]
            $row = Invoke-Measurement $method.Method $method.BlockSize $count $round
            $rows += $row
            Write-Output ("Q={0} round={1} {2} B={3}: {4:F3} ms" -f (2 * $count), $round, $method.Method, $method.BlockSize, $row.total_ms)
        }
    }
}
$summary = foreach ($group in ($rows | Group-Object queries_per_kind, method, block_size)) {
    $sorted = @($group.Group | Sort-Object total_ms)
    $selected = $sorted[[int][Math]::Floor($sorted.Count / 2)]
    [pscustomobject][ordered]@{
        method = $selected.method
        block_size = $selected.block_size
        total_queries = $selected.total_queries
        repetitions = $sorted.Count
        median_run = $selected.round
        build_ms = $selected.build_ms
        hit_ms = $selected.hit_ms
        miss_ms = $selected.miss_ms
        median_total_ms = $selected.total_ms
        min_total_ms = $sorted[0].total_ms
        max_total_ms = $sorted[-1].total_ms
        max_peak_process_commit_bytes = [long](($sorted.peak_process_commit_bytes | Measure-Object -Maximum).Maximum)
    }
}
$summary | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'summary.json') -Encoding UTF8
Write-Output "Results saved to $OutputDirectory"
