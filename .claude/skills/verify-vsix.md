---
name: verify-vsix
description: VSIX 파일 존재, 크기, 유효성 검증
outputs:
  - status: pass | fail
  - vsix_path: VSIX 파일 경로
  - vsix_size_mb: 파일 크기 (MB)
---

# Skill: verify-vsix

## 목적

`npx vsce package` 실행 후 생성된 VSIX 파일이 정상적인지 검증합니다.

## 검증 기준

| 항목 | 최소 기준 |
|------|-----------|
| 파일 존재 | `*.vsix` 루트에 1개 이상 |
| 파일 크기 | > 1 MB (정상 패키징 최소치) |
| 파일명 형식 | `claude-dev-X.XX.X.vsix` 또는 프로젝트명 기반 |

## PowerShell 검증 스크립트

```powershell
# VSIX 파일 탐색
$vsixFiles = Get-ChildItem -Filter "*.vsix" -ErrorAction SilentlyContinue

if ($vsixFiles.Count -eq 0) {
    Write-Host "[FAIL] VSIX 파일을 찾을 수 없습니다."
    Write-Host "       원인: npx vsce package 미실행 또는 빌드 실패"
    exit 1
}

# 가장 최근 VSIX 선택
$vsix = $vsixFiles | Sort-Object LastWriteTime -Descending | Select-Object -First 1
$sizeMB = [math]::Round($vsix.Length / 1MB, 2)

Write-Host "[VERIFY VSIX]"
Write-Host "  File : $($vsix.Name)"
Write-Host "  Size : $sizeMB MB"
Write-Host "  Time : $($vsix.LastWriteTime)"

if ($sizeMB -lt 1) {
    Write-Host "  [FAIL] 파일 크기가 너무 작습니다 ($sizeMB MB < 1 MB)"
    Write-Host "         빌드가 불완전했을 가능성 있음"
    exit 1
}

# 선택된 VSIX 경로를 환경변수에 저장 (smoke test에서 참조)
$env:CLINE_VSIX_PATH = $vsix.FullName
$env:CLINE_VSIX_NAME = $vsix.Name

Write-Host "  Status: PASS ✓"
Write-Host "  VSIX_PATH=$($vsix.FullName)"
exit 0
```

## 고급 검증 (선택적)

VSIX는 ZIP 형식이므로 내부 구조도 확인 가능:

```powershell
# VSIX를 임시 디렉토리에 압축 해제하여 내부 확인
$tempDir = "$env:TEMP\vsix-verify"
Expand-Archive $vsix.FullName -DestinationPath $tempDir -Force

# 필수 파일 확인
$required = @(
    "extension\dist\extension.js",
    "extension\package.json",
    "extension\webview-ui\build\index.html"
)

foreach ($rel in $required) {
    $fullPath = Join-Path $tempDir $rel
    if (Test-Path $fullPath) {
        Write-Host "  [OK] $rel"
    } else {
        Write-Host "  [MISSING] $rel"
    }
}

# 정리
Remove-Item $tempDir -Recurse -Force
```
