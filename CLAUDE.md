# Cline Build Automation — Project Rules

이 프로젝트는 Windows 환경에서 Cline VSCode Extension을 빌드/테스트하는 자동화 구성입니다.
Claude Code 에이전트는 아래 규칙을 **항상** 준수해야 합니다.

---

## 절대 규칙 (위반 금지)

### protoc 관련
- `grpc-tools`의 protoc (`node_modules/grpc-tools/bin/protoc`) 절대 사용 금지
  - Windows에서 crash 발생 가능
- 반드시 system protoc (`protoc`) 사용
- proto 생성 전에 TypeScript 빌드 시도 금지

### 의존성 설치
- `npm install`만 단독 실행 금지
- 반드시 `npm run install:all` 사용 (webview-ui 포함)

### build-proto.mjs 패치
- 빌드 전 항상 `scripts/build-proto.mjs` 파일에서 grpc-tools 참조 여부를 확인
- `require.resolve("grpc-tools/bin/protoc")` → `"protoc"` 치환이 적용되어 있어야 함
- 미패치 상태로 `npm run protos` 실행 금지

### 경로 표기
- PowerShell 스크립트에서 경로 구분자는 `\` 사용
- Node/mjs 스크립트 내부는 `/` 사용 허용

### 빌드 순서
반드시 아래 순서를 지킴:
1. 환경 검증 (node, protoc 버전 확인)
2. 의존성 설치
3. proto → TypeScript 생성 (ts_proto)
4. build-proto.mjs 패치 확인
5. protos 생성 (generated/)
6. TypeScript 컴파일 + esbuild
7. VSIX 패키징
8. 테스트

---

## 에러 처리 원칙

- 각 단계 실패 시 **즉시 중단**, 다음 단계로 진행하지 않음
- 실패 원인과 해결 방법을 명시적으로 출력
- 임시 수정(workaround) 적용 시 반드시 주석으로 이유 명시

---

## 파일 수정 범위

Claude가 수정 가능한 파일:
- `scripts/build-proto.mjs` (grpc-tools 패치 한정)
- `.claude/` 하위 파일들
- `scripts/` 하위 자동화 스크립트

Claude가 수정하면 안 되는 파일:
- `src/` 하위 소스 코드
- `proto/` 원본 파일
- `package.json` (의존성 변경 포함)

---

## 참조 문서

- workflows: `.claude/workflows/`
- skills: `.claude/skills/`
- 빌드 스크립트: `scripts/`
