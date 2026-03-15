---
name: verify-generated-output
description: npm run protos 실행 후 src/generated/ 구조 검증
outputs:
  - status: pass | fail
---

# Skill: verify-generated-output

## 목적

`npm run protos` 실행 후 `src/generated/` 디렉토리가 올바르게 생성되었는지 확인합니다.

## 검증 체크리스트

```
src/generated/
├── hosts/
│   ├── host-bridge-client-types.ts    ← 존재 권장
│   ├── standalone/
│   └── vscode/
└── (기타 .ts 파일들)
```

> 정확한 구조는 proto 정의와 build-proto.mjs에 따라 달라질 수 있음.
> 최소 조건: `src/generated/` 존재 + 내부 `.ts` 파일 1개 이상

## PowerShell 검증 스크립트

```powershell
$genDir = "src\generated"

if (-not (Test-Path $genDir)) {
    Write-Host "[FAIL] src/generated/ 디렉토리가 없습니다."
    Write-Host "       원인: npm run protos 미실행 또는 build-proto.mjs 패치 미적용"
    Write-Host "       해결: patch-build-proto skill 실행 후 npm run protos 재실행"
    exit 1
}

$tsFiles = Get-ChildItem $genDir -Recurse -Filter "*.ts"
$fileCount = $tsFiles.Count

if ($fileCount -eq 0) {
    Write-Host "[FAIL] src/generated/ 내 .ts 파일 없음"
    exit 1
}

Write-Host "[VERIFY generated output]"
Write-Host "  src/generated/  ✓  ($fileCount .ts files)"

# 구조 출력 (최대 10개)
$tsFiles | Select-Object -First 10 | ForEach-Object {
    Write-Host "    $($_.FullName.Replace((Get-Location).Path + '\', ''))"
}
if ($fileCount -gt 10) {
    Write-Host "    ... and $($fileCount - 10) more"
}

Write-Host "  Status: PASS ✓"
exit 0
```

## 실패 시 진단 트리

```
src/generated/ 없음
├── build-proto.mjs에 grpc-tools 참조 있음?
│   └── YES → patch-build-proto skill 실행 후 npm run protos 재실행
└── protoc PATH에 없음?
    └── YES → check-environment skill 실행
```
