$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$executable = Join-Path $PSScriptRoot '../bin/Release/SOSD.exe'
$dataset = Join-Path $PSScriptRoot '../data/books_200M_uint32'
if (!(Test-Path -LiteralPath $dataset -PathType Leaf)) {
    $dataset = Join-Path $PSScriptRoot '../data/books_10M_uint32'
}
if (!(Test-Path -LiteralPath $dataset -PathType Leaf)) {
    $dataset = Join-Path $PSScriptRoot '../data/demo_uint32'
}

if (!(Test-Path -LiteralPath $executable -PathType Leaf)) {
    Write-Host 'bin/Release/SOSD.exe 파일을 찾을 수 없습니다. 압축을 모두 풀어 주세요.'
    exit 1
}
if (!(Test-Path -LiteralPath $dataset -PathType Leaf)) {
    Write-Host '검색할 데이터 파일을 찾을 수 없습니다. data 폴더를 확인해 주세요.'
    exit 1
}

Write-Host 'SOSD 키 검색 (인덱스는 0부터 시작)'
Write-Host "사용 데이터  $(Split-Path -Leaf $dataset)"
Write-Host '0부터 4294967295 사이의 정수를 입력하세요. 빈 줄을 입력하면 종료합니다.'

while ($true) {
    Write-Host -NoNewline '검색할 숫자 > '
    $line = [Console]::ReadLine()
    if ($null -eq $line -or $line.Trim().Length -eq 0) {
        break
    }

    [uint32]$key = 0
    if (![uint32]::TryParse($line.Trim(), [Globalization.NumberStyles]::None,
            [Globalization.CultureInfo]::InvariantCulture, [ref]$key)) {
        Write-Host '0부터 4294967295 사이의 정수를 다시 입력하세요.'
        continue
    }

    $result = & $executable find $dataset ($key.ToString([Globalization.CultureInfo]::InvariantCulture))
    if ($LASTEXITCODE -eq 0) {
        Write-Host "검색 결과  $result"
    } else {
        Write-Host '검색 중 오류가 발생했습니다. 데이터 파일을 확인해 주세요.'
    }
}
