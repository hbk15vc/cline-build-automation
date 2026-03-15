---
name: smoke-test-vsix
description: VSIX를 VSCode에 설치하고 extension이 정상 로드되는지 확인
inputs:
  - vsix_path: "환경변수 CLINE_VSIX_PATH 또는 자동 탐색"
outputs:
  - status: pass | fail | vscode_not_found
---

# Skill: smoke-test-vsix

## 목적

빌드된 VSIX를 실제 VSCode에 설치하고, extension이 정상적으로 등록되는지 확인합니다.

## 전제 조건

- VSCode가 설치되어 있고 `code` CLI가 PATH에 있어야 함
- VSCode 설치 확인: `code --version`

## 실행 순서

### 1. VSCode CLI 확인

```powershell
$codeVersion = code --version 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "[SKIP] VSCode CLI를 찾을 수 없습니다."
    Write-Host "       'code' 명령이 PATH에 없음."
    Write-Host "       VSCode > View > Command Palette > 'Install code command in PATH' 실행 필요"
    exit 0  # SKIP (fail 아님, 선택적 단계)
}
Write-Host "  VSCode: $($codeVersion -split "`n" | Select -First 1)"
```

### 2. VSIX 경로 결정

```powershell
if ($env:CLINE_VSIX_PATH -and (Test-Path $env:CLINE_VSIX_PATH)) {
    $vsixPath = $env:CLINE_VSIX_PATH
} else {
    $vsix = Get-ChildItem -Filter "*.vsix" | Sort-Object LastWriteTime -Descending | Select -First 1
    if (-not $vsix) {
        Write-Host "[FAIL] VSIX 파일을 찾을 수 없음. verify-vsix skill을 먼저 실행하세요."
        exit 1
    }
    $vsixPath = $vsix.FullName
}
Write-Host "  VSIX: $vsixPath"
```

### 3. 기존 extension 제거 (선택)

```powershell
# 기존 버전 제거 (clean install을 위해)
$existingExts = code --list-extensions 2>&1 | Where-Object { $_ -match "saoudrizwan|cline" }
if ($existingExts) {
    Write-Host "  기존 설치 발견: $existingExts"
    # code --uninstall-extension $existingExts  ← 선택적 실행
}
```

### 4. VSIX 설치

```powershell
Write-Host "  설치 중..."
code --install-extension $vsixPath --force 2>&1
$installExit = $LASTEXITCODE

if ($installExit -ne 0) {
    Write-Host "[FAIL] VSIX 설치 실패 (exit code: $installExit)"
    exit 1
}
```

### 5. 설치 확인

```powershell
Start-Sleep -Seconds 2  # VSCode 등록 대기

$installed = code --list-extensions 2>&1 | Where-Object {
    $_ -match "saoudrizwan\.claude-dev" -or $_ -match "cline"
}

if ($installed) {
    Write-Host "  Extension 등록 확인: $installed  ✓"
    Write-Host "[SMOKE TEST] PASS ✓"
    exit 0
} else {
    Write-Host "[FAIL] Extension이 설치 후에도 목록에 없음"
    Write-Host "       수동 확인: code --list-extensions"
    exit 1
}
```

## 성공 출력 형식

```
[SMOKE TEST]
  VSCode  : 1.x.x
  VSIX    : claude-dev-3.72.0.vsix
  Install : OK
  Verify  : saoudrizwan.claude-dev  ✓
  Status  : PASS ✓
```

## 주의사항

- 이 단계는 VSCode가 설치된 환경에서만 의미 있음
- CI 환경(headless)에서는 `code` CLI 설치 여부에 따라 SKIP 처리
- 설치 후 실제 UI 동작 테스트는 이 Skill의 범위 밖 (별도 E2E 필요)

## 제거 방법 (롤백)

```powershell
code --uninstall-extension saoudrizwan.claude-dev
```
