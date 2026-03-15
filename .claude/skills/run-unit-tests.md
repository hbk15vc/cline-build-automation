---
name: run-unit-tests
description: npm test 실행 및 결과 파싱/리포트
outputs:
  - status: pass | fail | no_tests
  - passed: 통과 수
  - failed: 실패 수
  - summary: 텍스트 요약
---

# Skill: run-unit-tests

## 목적

`npm test` 실행 후 결과를 파싱하여 요약 리포트를 출력합니다.

## 실행

```powershell
npm test 2>&1 | Tee-Object -FilePath ".\.claude\test-results\last-run.txt"
$exitCode = $LASTEXITCODE
```

결과 파일을 `.claude/test-results/last-run.txt`에 저장합니다.

## 결과 파싱 로직

Mocha / Jest 출력 패턴 파싱:

```powershell
$output = Get-Content ".\.claude\test-results\last-run.txt" -Raw

# Mocha 패턴: "X passing", "X failing"
if ($output -match "(\d+) passing") {
    $passed = [int]$Matches[1]
} else { $passed = 0 }

if ($output -match "(\d+) failing") {
    $failed = [int]$Matches[1]
} else { $failed = 0 }

# Jest 패턴: "Tests: X passed, X failed"
if ($output -match "Tests:\s+(\d+) passed") {
    $passed = [int]$Matches[1]
}
if ($output -match "(\d+) failed") {
    $failed = [int]$Matches[1]
}

Write-Host "[UNIT TESTS]"
Write-Host "  Passed : $passed"
Write-Host "  Failed : $failed"

if ($exitCode -ne 0 -or $failed -gt 0) {
    Write-Host "  Status : FAIL ✗"
    Write-Host ""
    Write-Host "실패한 테스트:"
    # 실패 케이스 출력 (failing 섹션 추출)
    $output -split "`n" | Where-Object { $_ -match "^\s+(✗|×|\d+\)|failing|FAIL)" } |
        Select-Object -First 20 |
        ForEach-Object { Write-Host "    $_" }
    exit 1
} else {
    Write-Host "  Status : PASS ✓"
    exit 0
}
```

## 테스트 없는 경우 처리

`package.json`의 test 스크립트가 없거나 `echo "no test"` 형태인 경우:

```powershell
$pkg = Get-Content "package.json" | ConvertFrom-Json
$testScript = $pkg.scripts.test

if ($testScript -match "echo|no test") {
    Write-Host "[UNIT TESTS] SKIP — 테스트 스크립트 없음"
    exit 0
}
```

## 결과 디렉토리

```
.claude/
└── test-results/
    ├── last-run.txt      ← 최근 실행 결과 전체
    └── history.log       ← 날짜별 pass/fail 기록
```

## history.log 형식

```
2024-01-15T10:30:00 | PASS | 42 passed, 0 failed | build v3.72.0
2024-01-14T09:15:00 | FAIL | 40 passed, 2 failed | build v3.71.0
```
