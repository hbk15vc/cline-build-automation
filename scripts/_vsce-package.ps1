Set-Location "c:\Users\hobum.kwon\Downloads\cline-build-automation\cline"
Write-Host "Running vsce package..."
npx vsce package
if ($LASTEXITCODE -ne 0) {
    Write-Host "FAIL: vsce package failed (exit code: $LASTEXITCODE)" -ForegroundColor Red
    exit 1
}
$vsix = Get-ChildItem -Filter "*.vsix" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if ($vsix) {
    $sizeMB = [math]::Round($vsix.Length / 1MB, 2)
    Write-Host "SUCCESS: $($vsix.Name) ($sizeMB MB)" -ForegroundColor Green
} else {
    Write-Host "FAIL: No .vsix file found" -ForegroundColor Red
    exit 1
}
