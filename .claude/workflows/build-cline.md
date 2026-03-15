---
name: build-cline
description: Cline VSCode Extension 전체 빌드 + 테스트 워크플로우 (Windows)
trigger: "cline 빌드해줘" | "빌드 시작" | "build cline"
skills:
  - check-environment
  - patch-build-proto
  - verify-proto-output
  - verify-generated-output
  - verify-vsix
  - smoke-test-vsix
  - run-unit-tests
---

# Workflow: Cline 전체 빌드 + 테스트

## 개요

```
[환경 검증] → [의존성] → [proto 생성] → [protos] → [빌드] → [패키징] → [테스트]
```

실패한 단계에서 즉시 중단. 이전 단계 성공 없이 다음 단계 진행 금지.

---

## Step 1: 환경 검증

**Skill 호출**: `check-environment`

검증 항목:
- `node --version` → v20.x 확인
- `npm --version` → v10.x 이상 확인
- `protoc --version` → libprotoc 출력 확인 (버전 무관, 존재 여부)
- `npx vsce --version` → vsce 설치 여부

실패 조건:
- Node가 v20.x가 아닌 경우 → 중단, nvm 사용 안내
- protoc이 PATH에 없는 경우 → 중단, 설치 가이드 출력

성공 체크포인트: 모든 도구가 응답하면 Step 2 진행.

---

## Step 2: 의존성 설치

```powershell
npm run install:all
```

내부 동작:
1. 루트 `npm install`
2. `cd webview-ui && npm install`

실패 조건:
- exit code != 0
- `node_modules/` 미생성
- `webview-ui/node_modules/` 미생성

성공 체크포인트: 양쪽 `node_modules/` 디렉토리 존재 확인.

---

## Step 3: proto → TypeScript 생성

**Skill 호출**: `patch-build-proto` (사전 패치 확인)

```powershell
npx protoc `
  --proto_path=proto `
  --plugin=protoc-gen-ts_proto=.\node_modules\.bin\protoc-gen-ts_proto.cmd `
  --ts_proto_out=src\shared\proto `
  --ts_proto_opt=env=both,esModuleInterop=true,outputServices=generic-definitions,outputIndex=true,useOptionals=none,useDate=false `
  proto\cline\*.proto proto\host\*.proto
```

**Skill 호출**: `verify-proto-output`

성공 체크포인트:
- `src/shared/proto/index.ts` 존재
- `src/shared/proto/cline/` 디렉토리 존재
- `src/shared/proto/host/` 디렉토리 존재

---

## Step 4: build-proto.mjs 패치 확인

**Skill 호출**: `patch-build-proto`

확인 사항:
- `scripts/build-proto.mjs` 내 `grpc-tools` 참조 여부
- 패치 미적용 시 자동 치환:
  - Before: `require.resolve("grpc-tools/bin/protoc")`
  - After: `"protoc"`

패치 상태를 로그에 명시 (이미 적용됨 / 새로 적용함).

---

## Step 5: protos 생성

```powershell
npm run protos
```

**Skill 호출**: `verify-generated-output`

성공 체크포인트:
- `src/generated/` 디렉토리 존재
- 내부에 `.ts` 파일 1개 이상 존재

---

## Step 6: TypeScript 컴파일 + Extension 빌드

```powershell
npm run package
```

내부적으로 실행:
- `check-types` (tsc --noEmit)
- `build:webview` (webview-ui 빌드)
- `lint`
- `esbuild --production`

실패 조건:
- TypeScript 타입 에러
- webview 빌드 실패
- lint 에러

성공 체크포인트:
- `dist/` 존재
- `out/` 존재
- `webview-ui/build/` 존재

---

## Step 7: VSIX 패키징

```powershell
npx vsce package
```

**Skill 호출**: `verify-vsix`

성공 체크포인트:
- `*.vsix` 파일 루트에 존재
- 파일 크기 > 1MB (정상 패키징 최소 기준)

---

## Step 8: 유닛 테스트

**Skill 호출**: `run-unit-tests`

```powershell
npm test
```

실패 시: 테스트 결과 요약 출력 후 중단.
성공 시: 통과 케이스 수 출력.

---

## Step 9: VSIX 설치 + Smoke Test

**Skill 호출**: `smoke-test-vsix`

```powershell
# VSIX 파일명 동적 탐색
$vsix = Get-ChildItem -Filter "*.vsix" | Select-Object -First 1
code --install-extension $vsix.Name
```

동작 확인 항목:
- VSCode에 Cline extension이 로드됨
- 설치 후 `code --list-extensions | grep saoudrizwan` 출력 확인

---

## 전체 성공 출력 형식

```
========================================
  Cline Build Complete
========================================
  Node:        v20.x.x
  protoc:      libprotoc 27.x
  VSIX:        claude-dev-x.x.x.vsix (xMB)
  Unit Tests:  xx passed, 0 failed
  Extension:   Installed ✓
========================================
```

---

## 실패 시 빠른 진단 가이드

| 증상 | 원인 | 대응 |
|------|------|------|
| protoc crash | grpc-tools 사용 | patch-build-proto skill 실행 |
| `src/shared/proto` 비어있음 | Step 3 미실행 | proto 생성 재실행 |
| `src/generated` 없음 | Step 5 미실행 | npm run protos 재실행 |
| TypeScript 에러 | proto 타입 불일치 | Step 3 → 5 재실행 |
| webview 빌드 실패 | webview-ui 의존성 없음 | npm run install:all 재실행 |
