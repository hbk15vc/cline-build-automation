# check-env.ps1
# 빌드 전 필수 도구 존재/버전 검증 독립 실행
# 사용법: .\scripts\check-env.ps1

Write-Host ""
Write-Host "[ENV CHECK]" -ForegroundColor Cyan

$allPass = $true

# Node.js
try {
    $nodeVer = node --version 2>&1
    $major = [int]($nodeVer -replace 'v(\d+)\..*', '$1')
    if ($major -eq 20) {
        Write-Host "  Node.js  : $nodeVer  ✓" -ForegroundColor Green
    } else {
        Write-Host "  Node.js  : $nodeVer  ⚠ (v20 권장)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "  Node.js  : NOT FOUND  ✗" -ForegroundColor Red
    $allPass = $false
}

# npm
try {
    $npmVer = npm --version 2>&1
    Write-Host "  npm      : $npmVer  ✓" -ForegroundColor Green
} catch {
    Write-Host "  npm      : NOT FOUND  ✗" -ForegroundColor Red
    $allPass = $false
}

# protoc
try {
    $protocVer = protoc --version 2>&1
    if ($protocVer -match "libprotoc") {
        Write-Host "  protoc   : $protocVer  ✓" -ForegroundColor Green
    } else {
        Write-Host "  protoc   : 응답 이상 ($protocVer)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "  protoc   : NOT FOUND  ✗" -ForegroundColor Red
    Write-Host "             → https://github.com/protocolbuffers/protobuf/releases" -ForegroundColor DarkGray
    $allPass = $false
}

# vsce
try {
    $vsceVer = npx vsce --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  vsce     : $vsceVer  ✓" -ForegroundColor Green
    } else {
        Write-Host "  vsce     : 미설치  ⚠ (npm install -g @vscode/vsce)" -ForegroundColor Yellow
    }
} catch {
    Write-Host "  vsce     : 확인 실패" -ForegroundColor Yellow
}

# ts_proto 플러그인
if (Test-Path ".\node_modules\.bin\protoc-gen-ts_proto.cmd") {
    Write-Host "  ts_proto : found  ✓" -ForegroundColor Green
} else {
    Write-Host "  ts_proto : NOT FOUND  ⚠ (npm run install:all 실행 필요)" -ForegroundColor Yellow
}

# VSCode CLI
try {
    $codeVer = code --version 2>&1
    $codeFirst = $codeVer -split "`n" | Select-Object -First 1
    Write-Host "  code CLI : $codeFirst  ✓" -ForegroundColor Green
} catch {
    Write-Host "  code CLI : NOT FOUND  ⚠ (smoke test 불가)" -ForegroundColor Yellow
}

Write-Host ""
if ($allPass) {
    Write-Host "  결과: 모든 필수 도구 확인 완료 ✓" -ForegroundColor Green
} else {
    Write-Host "  결과: 일부 도구 누락 — 위 항목을 해결 후 빌드 시작하세요" -ForegroundColor Red
    exit 1
}
