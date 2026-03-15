---
name: verify-proto-output
description: ts_proto로 생성된 src/shared/proto 구조 검증
outputs:
  - status: pass | fail
  - missing_files: 누락된 파일 목록
---

# Skill: verify-proto-output

## 목적

`npx protoc` 실행 후 `src/shared/proto/`에 올바른 파일이 생성되었는지 확인합니다.

## 검증 체크리스트

### 필수 파일/디렉토리

```
src/shared/proto/
├── index.ts              ← 반드시 존재
├── index.cline.ts        ← 반드시 존재 (없을 수도 있음, 경고)
├── cline/                ← 디렉토리 반드시 존재
│   └── *.ts              ← 1개 이상
└── host/                 ← 디렉토리 반드시 존재
    └── *.ts              ← 1개 이상
```

### PowerShell 검증 스크립트

```powershell
$protoOut = "src\shared\proto"
$checks = @(
    @{ Path = "$protoOut\index.ts";   Label = "index.ts" },
    @{ Path = "$protoOut\cline";      Label = "cline/ directory" },
    @{ Path = "$protoOut\host";       Label = "host/ directory" }
)

$failed = @()
foreach ($check in $checks) {
    if (Test-Path $check.Path) {
        Write-Host "  [OK] $($check.Label)"
    } else {
        Write-Host "  [MISSING] $($check.Label)"
        $failed += $check.Label
    }
}

# 각 디렉토리 내 파일 수 확인
$clineFiles = (Get-ChildItem "$protoOut\cline" -Filter "*.ts" -ErrorAction SilentlyContinue).Count
$hostFiles  = (Get-ChildItem "$protoOut\host"  -Filter "*.ts" -ErrorAction SilentlyContinue).Count

Write-Host "  cline/ : $clineFiles .ts files"
Write-Host "  host/  : $hostFiles .ts files"

if ($clineFiles -eq 0) { $failed += "cline/*.ts" }
if ($hostFiles  -eq 0) { $failed += "host/*.ts" }

if ($failed.Count -eq 0) {
    Write-Host "[PROTO OUTPUT] PASS ✓"
    exit 0
} else {
    Write-Host "[PROTO OUTPUT] FAIL — missing: $($failed -join ', ')"
    Write-Host ""
    Write-Host "재실행 방법:"
    Write-Host "  npx protoc --proto_path=proto ..."
    exit 1
}
```

## 실패 시 자동 재시도 로직

실패 시 Claude Code는 아래를 시도합니다:
1. proto 파일 존재 여부 확인 (`proto/cline/*.proto`, `proto/host/*.proto`)
2. `protoc-gen-ts_proto.cmd` 존재 여부 재확인
3. 문제 원인 특정 후 재실행 제안

## 성공 출력

```
[VERIFY proto output]
  src/shared/proto/index.ts      ✓
  src/shared/proto/cline/        ✓  (N files)
  src/shared/proto/host/         ✓  (N files)
  Status: PASS
```
