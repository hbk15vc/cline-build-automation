# patch-build-proto.ps1
# scripts/build-proto.mjs의 grpc-tools 참조를 system protoc으로 치환
# 독립 실행 가능: .\scripts\patch-build-proto.ps1

$targetFile = "scripts\build-proto.mjs"

Write-Host "[patch-build-proto]"

if (-not (Test-Path $targetFile)) {
    Write-Host "  SKIP: $targetFile 없음"
    exit 0
}

$content = Get-Content $targetFile -Raw
$original = $content

# grpc-tools 참조 패턴 치환 (작은따옴표/큰따옴표 모두 처리)
$content = $content -replace `
    'require\.resolve\([''"]grpc-tools/bin/protoc[''\"]\)', `
    '"protoc" /* patched: use system protoc — grpc-tools crashes on Windows */'

if ($content -eq $original) {
    Write-Host "  STATUS: already_patched — 변경 없음 ✓"
} else {
    Set-Content $targetFile $content -Encoding UTF8
    Write-Host "  STATUS: patched ✓"
    Write-Host "  CHANGE: require.resolve(`"grpc-tools/bin/protoc`") → `"protoc`""
}

# 잔여 grpc-tools 참조 확인
$remaining = Select-String -Path $targetFile -Pattern "grpc-tools" -ErrorAction SilentlyContinue
if ($remaining) {
    Write-Host "  WARN: 다른 grpc-tools 참조가 남아있습니다:"
    $remaining | ForEach-Object { Write-Host "    Line $($_.LineNumber): $($_.Line.Trim())" }
}

exit 0
