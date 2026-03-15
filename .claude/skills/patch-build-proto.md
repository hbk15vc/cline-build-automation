---
name: patch-build-proto
description: scripts/build-proto.mjs의 grpc-tools protoc 참조를 system protoc으로 패치
inputs:
  - target_file: "scripts/build-proto.mjs"
outputs:
  - patch_status: already_patched | patched | not_found
---

# Skill: patch-build-proto

## 목적

`scripts/build-proto.mjs`가 `grpc-tools`의 protoc을 사용하면 Windows에서 crash가 발생합니다.
이 Skill은 해당 참조를 찾아 system protoc으로 안전하게 치환합니다.

## 실행 순서

### 1. 파일 존재 확인

```powershell
Test-Path "scripts\build-proto.mjs"
```

없으면: `[SKIP] scripts/build-proto.mjs 없음 — 패치 불필요`

### 2. 현재 상태 확인

파일 내용에서 아래 패턴 검색:

```javascript
// 패치 대상 패턴
require.resolve("grpc-tools/bin/protoc")

// 또는
require.resolve('grpc-tools/bin/protoc')
```

이미 `"protoc"` 단독 문자열이면 → `already_patched` 상태로 종료.

### 3. 패치 적용

```javascript
// Before (두 따옴표 형태 모두 처리)
const protoc = require.resolve("grpc-tools/bin/protoc")
const protoc = require.resolve('grpc-tools/bin/protoc')

// After
const protoc = "protoc"  // patched: use system protoc (grpc-tools crashes on Windows)
```

Node.js 스크립트로 치환:
```javascript
import { readFileSync, writeFileSync } from 'fs';

const filePath = 'scripts/build-proto.mjs';
let content = readFileSync(filePath, 'utf8');

const before = content;
content = content.replace(
  /require\.resolve\(['"]grpc-tools\/bin\/protoc['"]\)/g,
  '"protoc" // patched: use system protoc (grpc-tools crashes on Windows)'
);

if (content === before) {
  console.log('[PATCH] already_patched — no changes needed');
} else {
  writeFileSync(filePath, content, 'utf8');
  console.log('[PATCH] patched — grpc-tools → system protoc');
}
```

### 4. 패치 검증

```powershell
Select-String -Path "scripts\build-proto.mjs" -Pattern "grpc-tools"
```

출력이 없으면 패치 성공.

## 출력 형식

```
[PATCH build-proto.mjs]
  Status: patched  ✓
  Change: require.resolve("grpc-tools/bin/protoc") → "protoc"
  File  : scripts/build-proto.mjs
```

또는:
```
[PATCH build-proto.mjs]
  Status: already_patched  ✓ (변경 없음)
```

## 주의사항

- 이 패치는 `git diff`에 표시됩니다. 의도적인 변경입니다.
- 업스트림 업데이트로 파일이 변경될 경우 재패치 필요
- `grpc-tools` 자체를 제거하지 않음 (다른 의존성에서 사용 가능)
