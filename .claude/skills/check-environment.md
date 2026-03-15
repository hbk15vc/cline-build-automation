---
name: check-environment
description: 빌드 전 필수 도구 존재 및 버전 검증
inputs:
  - node_required_major: "20"
outputs:
  - status: pass | fail
  - details: 각 도구별 버전 정보
---

# Skill: check-environment

## 목적

빌드 시작 전 필수 도구가 올바르게 설치되어 있는지 확인합니다.
하나라도 실패하면 빌드를 중단해야 합니다.

## 실행 순서

### 1. Node.js 버전 확인

```powershell
node --version
```

파싱 방법:
- 출력에서 메이저 버전 추출
- `v20.x.x` 형태 → 메이저 `20` 확인
- 20이 아니면 FAIL

실패 메시지:
```
[FAIL] Node.js v20 필요. 현재: vXX.x.x
       해결: nvm use 20  또는  https://nodejs.org/en/download
```

### 2. npm 버전 확인

```powershell
npm --version
```

- v10.x 이상이면 PASS
- 그 이하면 WARNING (중단하지 않음, 경고만)

### 3. protoc 확인

```powershell
protoc --version
```

- 출력이 `libprotoc X.X` 형태이면 PASS
- 명령어를 찾을 수 없으면 FAIL

실패 메시지:
```
[FAIL] protoc을 찾을 수 없습니다.
       해결:
       1. https://github.com/protocolbuffers/protobuf/releases 에서
          protoc-27.x-win64.zip 다운로드
       2. C:\protoc\bin\ 에 압축 해제
       3. PATH에 C:\protoc\bin 추가
       4. 터미널 재시작 후 재시도
```

### 4. vsce 확인

```powershell
npx vsce --version
```

- 버전 출력되면 PASS
- 없으면 WARNING + 자동 설치 제안:
  ```
  [WARN] vsce 미설치. 설치 중...
  npm install -g @vscode/vsce
  ```

### 5. ts-proto 플러그인 확인

```powershell
Test-Path ".\node_modules\.bin\protoc-gen-ts_proto.cmd"
```

- 존재하면 PASS
- 없으면 WARN (Step 2 의존성 설치 후 재확인 필요)

## 성공 출력 형식

```
[ENV CHECK]
  Node.js  : v20.x.x  ✓
  npm      : 10.x.x   ✓
  protoc   : libprotoc 27.x  ✓
  vsce     : x.x.x    ✓
  ts_proto : found    ✓
```

## 사용 방법

Workflow에서 Step 1에서 호출.
단독 실행 시:
```
Claude Code에서: "환경 체크 해줘"
```
