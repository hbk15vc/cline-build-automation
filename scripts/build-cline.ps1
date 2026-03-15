# build-cline.ps1
# Cline VSCode Extension 전체 빌드 + 테스트 자동화 스크립트 (Windows)
# 사용법: .\scripts\build-cline.ps1 [-SkipTests] [-SkipInstall] [-Verbose]

param(
    [switch]$SkipTests,
    [switch]$SkipInstall,
    [switch]$SkipSmokeTest,
    [switch]$Verbose
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# protoc 경로 고정 (grpc-tools 대신 시스템 protoc 사용)
$env:PATH = "C:\Users\hobum.kwon\Downloads\protoc-34.0-win64\bin;" + $env:PATH

# ─────────────────────────────────────────
#  유틸리티
# ─────────────────────────────────────────

function Write-Step($step, $msg) {
    Write-Host ""
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
    Write-Host "  Step $step : $msg" -ForegroundColor Cyan
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor DarkGray
}

function Write-OK($msg)   { Write-Host "  [OK]   $msg" -ForegroundColor Green }
function Write-FAIL($msg) { Write-Host "  [FAIL] $msg" -ForegroundColor Red }
function Write-WARN($msg) { Write-Host "  [WARN] $msg" -ForegroundColor Yellow }
function Write-INFO($msg) { Write-Host "  [INFO] $msg" -ForegroundColor Gray }

function Assert-ExitCode($step) {
    if ($LASTEXITCODE -ne 0) {
        Write-FAIL "Step '$step' 실패 (exit code: $LASTEXITCODE)"
        Write-Host ""
        Write-Host "빌드 중단됨. 위 에러 메시지를 확인하세요." -ForegroundColor Red
        exit 1
    }
}

$buildStart = Get-Date

# ─────────────────────────────────────────
#  Step 0: Cline 소스 다운로드
# ─────────────────────────────────────────
Write-Step 0 "Cline 소스 확인"

if (-not (Test-Path "cline")) {
    Write-INFO "cline 폴더 없음 → GitHub에서 클론 중..."
    git clone https://github.com/cline/cline.git cline
    Assert-ExitCode "git clone cline"
    Write-OK "cline 클론 완료"
} else {
    Write-OK "cline 폴더 이미 존재 — 다운로드 생략"
}

# build-proto.mjs 패치: grpc-tools protoc → system protoc (Windows crash 방지)
$buildProtoPath = "cline\scripts\build-proto.mjs"
if (Test-Path $buildProtoPath) {
    $content = Get-Content $buildProtoPath -Raw
    if ($content -match 'path\.join\(require\.resolve\("grpc-tools"\),\s*"\.\./bin/protoc"\)') {
        Write-INFO "build-proto.mjs 패치 적용 중 (grpc-tools → system protoc)..."
        $content = $content -replace 'path\.join\(require\.resolve\("grpc-tools"\),\s*"\.\./bin/protoc"\)', '"protoc" /* patched: system protoc (grpc-tools crashes on Windows) */'
        Set-Content $buildProtoPath $content -NoNewline
        Write-OK "build-proto.mjs 패치 완료"
    } elseif ($content -match 'const PROTOC\s*=\s*"protoc"') {
        Write-OK "build-proto.mjs 이미 패치됨 — 생략"
    } else {
        Write-WARN "build-proto.mjs 패치 패턴 미발견 — 수동 확인 필요"
    }
}

Write-INFO "cline 디렉토리로 이동..."
Set-Location cline
Write-OK "작업 디렉토리: $(Get-Location)"

# ─────────────────────────────────────────
#  Step 1: 환경 검증
# ─────────────────────────────────────────
Write-Step 1 "환경 검증"

# Node.js
$nodeVersion = node --version 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-FAIL "Node.js를 찾을 수 없습니다."
    Write-Host "         https://nodejs.org/en/download (v20 LTS 권장)"
    exit 1
}
$nodeMajor = [int]($nodeVersion -replace 'v(\d+)\..*', '$1')
if ($nodeMajor -ne 20) {
    Write-WARN "Node.js v20 권장. 현재: $nodeVersion"
    Write-INFO "nvm use 20  또는  nvm install 20"
} else {
    Write-OK "Node.js $nodeVersion"
}

# npm
$npmVersion = npm --version 2>&1
Write-OK "npm $npmVersion"

# protoc
$protocVersion = protoc --version 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-FAIL "protoc not found."
    Write-Host "  Fix:"
    Write-Host "  1. Download protoc-27.x-win64.zip from https://github.com/protocolbuffers/protobuf/releases"
    Write-Host "  2. Extract to C:\protoc\bin\"
    Write-Host "  3. Add C:\protoc\bin to system PATH"
    Write-Host "  4. Restart terminal"
    exit 1
}
Write-OK "protoc ($protocVersion)"

# ts_proto 플러그인
if (Test-Path ".\node_modules\.bin\protoc-gen-ts_proto.cmd") {
    Write-OK "protoc-gen-ts_proto 플러그인 존재"
} else {
    Write-WARN "protoc-gen-ts_proto 없음 — 의존성 설치 후 재확인됩니다"
}

# ─────────────────────────────────────────
#  Step 2: 의존성 설치
# ─────────────────────────────────────────
if (-not $SkipInstall) {
    Write-Step 2 "의존성 설치 (npm run install:all)"
    npm run install:all
    Assert-ExitCode "install:all"

    if (-not (Test-Path "node_modules")) {
        Write-FAIL "node_modules 미생성"
        exit 1
    }
    if (-not (Test-Path "webview-ui\node_modules")) {
        Write-FAIL "webview-ui\node_modules 미생성"
        exit 1
    }
    Write-OK "의존성 설치 완료"
} else {
    Write-Step 2 "의존성 설치 [SKIP]"
    Write-INFO "-SkipInstall 플래그로 생략"
}

# ─────────────────────────────────────────
#  Step 3: proto → TypeScript 생성
# ─────────────────────────────────────────
Write-Step 3 "proto → TypeScript 생성 (ts_proto)"

# proto 파일 존재 확인
if (-not (Test-Path "proto\cline")) {
    Write-FAIL "proto\cline\ 디렉토리 없음. 올바른 Cline 레포지토리인지 확인하세요."
    exit 1
}

# src/shared/proto 디렉토리 준비
if (-not (Test-Path "src\shared\proto")) {
    New-Item -ItemType Directory -Path "src\shared\proto" -Force | Out-Null
    Write-INFO "src\shared\proto 디렉토리 생성"
}

npx protoc `
    --proto_path=proto `
    "--plugin=protoc-gen-ts_proto=.\node_modules\.bin\protoc-gen-ts_proto.cmd" `
    --ts_proto_out=src\shared\proto `
    "--ts_proto_opt=env=both,esModuleInterop=true,outputServices=generic-definitions,outputIndex=true,useOptionals=none,useDate=false" `
    proto\cline\*.proto proto\host\*.proto

Assert-ExitCode "proto generation"

# 검증
$protoChecks = @("src\shared\proto\index.ts", "src\shared\proto\cline", "src\shared\proto\host")
$protoFailed = @()
foreach ($p in $protoChecks) {
    if (Test-Path $p) { Write-OK $p }
    else {
        Write-FAIL "누락: $p"
        $protoFailed += $p
    }
}
if ($protoFailed.Count -gt 0) {
    Write-FAIL "proto 생성 불완전. 위 항목을 확인하세요."
    exit 1
}

# ─────────────────────────────────────────
#  Step 4: build-proto.mjs 패치
# ─────────────────────────────────────────
Write-Step 4 "build-proto.mjs 패치 확인"

$buildProtoFile = "scripts\build-proto.mjs"
if (Test-Path $buildProtoFile) {
    $content = Get-Content $buildProtoFile -Raw
    if ($content -match 'require\.resolve\([''"]grpc-tools/bin/protoc[''\"]\)') {
        Write-INFO "grpc-tools 참조 발견 → 패치 적용 중..."
        $patched = $content -replace `
            'require\.resolve\([''"]grpc-tools/bin/protoc[''\"]\)', `
            '"protoc" /* patched: system protoc (grpc-tools crashes on Windows) */'
        Set-Content $buildProtoFile $patched -Encoding UTF8
        Write-OK "패치 적용 완료"
    } else {
        Write-OK "이미 패치됨 (변경 없음)"
    }
} else {
    Write-WARN "scripts\build-proto.mjs 없음 — 패치 생략"
}

# ─────────────────────────────────────────
#  Step 5: protos 생성
# ─────────────────────────────────────────
Write-Step 5 "protos 생성 (npm run protos)"

npm run protos
Assert-ExitCode "npm run protos"

# src/generated 검증
if (-not (Test-Path "src\generated")) {
    Write-FAIL "src\generated\ 미생성"
    exit 1
}
$genCount = (Get-ChildItem "src\generated" -Recurse -Filter "*.ts").Count
if ($genCount -eq 0) {
    Write-FAIL "src\generated\ 내 .ts 파일 없음"
    exit 1
}
Write-OK "src\generated\ 생성 완료 ($genCount .ts files)"

# ─────────────────────────────────────────
#  Step 6: 빌드 + VSIX 패키징 (vsce package)
# ─────────────────────────────────────────
# vsce package가 내부적으로 vscode:prepublish → npm run package를 실행하므로
# 별도 npm run package 단계 없이 한 번에 처리
Write-Step 6 "빌드 + VSIX 패키징 (npx vsce package)"

npx vsce package --no-dependencies
Assert-ExitCode "vsce package"

# 빌드 출력 검증
$buildChecks = @("dist", "webview-ui\build")
foreach ($p in $buildChecks) {
    if (Test-Path $p) { Write-OK $p }
    else { Write-WARN "미생성: $p (빌드 경고)" }
}

$vsix = Get-ChildItem -Filter "*.vsix" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $vsix) {
    Write-FAIL "VSIX 파일 생성 안 됨"
    exit 1
}
$vsixSizeMB = [math]::Round($vsix.Length / 1MB, 2)
if ($vsixSizeMB -lt 1) {
    Write-FAIL "VSIX 크기 이상: $vsixSizeMB MB (1 MB 미만 — 빌드 불완전)"
    exit 1
}
Write-OK "$($vsix.Name) ($vsixSizeMB MB)"
$env:CLINE_VSIX_PATH = $vsix.FullName
$env:CLINE_VSIX_NAME = $vsix.Name

# ─────────────────────────────────────────
#  Step 7: 유닛 테스트
# ─────────────────────────────────────────
if (-not $SkipTests) {
    Write-Step 7 "유닛 테스트 (npm test)"

    $testResultDir = ".claude\test-results"
    if (-not (Test-Path $testResultDir)) {
        New-Item -ItemType Directory -Path $testResultDir -Force | Out-Null
    }

    $testLog = "$testResultDir\last-run.txt"
    npm test 2>&1 | Tee-Object -FilePath $testLog
    $testExit = $LASTEXITCODE

    # 결과 파싱
    $output = Get-Content $testLog -Raw -ErrorAction SilentlyContinue
    $passed = 0; $failed = 0

    if ($output -match "(\d+) passing")  { $passed = [int]$Matches[1] }
    if ($output -match "(\d+) failing")  { $failed = [int]$Matches[1] }
    if ($output -match "Tests:.*?(\d+) passed") { $passed = [int]$Matches[1] }
    if ($output -match "(\d+) failed")   { $failed = [int]$Matches[1] }

    # history.log 기록
    $timestamp = Get-Date -Format "yyyy-MM-ddTHH:mm:ss"
    $vsixName = $env:CLINE_VSIX_NAME
    $histEntry = "$timestamp | $(if ($testExit -eq 0) {'PASS'} else {'FAIL'}) | $passed passed, $failed failed | $vsixName"
    Add-Content "$testResultDir\history.log" $histEntry

    if ($testExit -ne 0 -or $failed -gt 0) {
        Write-FAIL "테스트 실패: $passed passed, $failed failed"
        exit 1
    }

    Write-OK "테스트 통과: $passed passed, $failed failed"
} else {
    Write-Step 8 "유닛 테스트 [SKIP]"
    Write-INFO "-SkipTests 플래그로 생략"
}

# ─────────────────────────────────────────
#  Step 8: VSIX 설치 + Smoke Test
# ─────────────────────────────────────────
if (-not $SkipSmokeTest) {
    Write-Step 8 "VSIX 설치 + Smoke Test"

    $codeVersion = code --version 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-WARN "VSCode CLI ('code') 없음 — Smoke Test 생략"
        Write-INFO "VSCode > Command Palette > 'Install code command in PATH' 실행 후 재시도"
    } else {
        Write-INFO "VSCode: $($codeVersion -split "`n" | Select-Object -First 1)"
        Write-INFO "설치 중: $($env:CLINE_VSIX_NAME)"

        code --install-extension $env:CLINE_VSIX_PATH --force 2>&1
        Assert-ExitCode "VSIX install"

        Start-Sleep -Seconds 2

        $installed = code --list-extensions 2>&1 | Where-Object {
            $_ -match "saoudrizwan\.claude-dev" -or $_ -match "cline"
        }

        if ($installed) {
            Write-OK "Extension 등록 확인: $installed"
        } else {
            Write-WARN "Extension 목록에서 확인 불가 (설치는 성공했을 수 있음)"
            Write-INFO "수동 확인: code --list-extensions"
        }
    }
} else {
    Write-Step 9 "Smoke Test [SKIP]"
    Write-INFO "-SkipSmokeTest 플래그로 생략"
}

# ─────────────────────────────────────────
#  완료 요약
# ─────────────────────────────────────────
$elapsed = (Get-Date) - $buildStart
$elapsedStr = "{0:mm}m {0:ss}s" -f $elapsed

Write-Host ""
Write-Host "════════════════════════════════════════════" -ForegroundColor Green
Write-Host "  Cline Build Complete" -ForegroundColor Green
Write-Host "════════════════════════════════════════════" -ForegroundColor Green
Write-Host "  Node    : $nodeVersion"
Write-Host "  protoc  : $protocVersion"
Write-Host "  VSIX    : $($vsix.Name) ($vsixSizeMB MB)"
Write-Host "  Elapsed : $elapsedStr"
Write-Host "════════════════════════════════════════════" -ForegroundColor Green
Write-Host ""
