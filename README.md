# Cline Build Automation — 파일 구조 및 사용 가이드

이 구성은 Windows 환경에서 Cline VSCode Extension을 자동으로 빌드하고 테스트하기 위한
Claude Code Rules + Workflow + Skills + PowerShell 스크립트 세트입니다.

---

## 파일 구조

```
cline/                              ← Cline 레포 루트 (git clone 위치)
│
├── CLAUDE.md                       ← [Rules] Claude Code 전역 규칙
│
├── .claude/
│   ├── rules/
│   │   └── windows-build.md        ← [Rules] Windows 플랫폼 특화 규칙
│   │
│   ├── workflows/
│   │   └── build-cline.md          ← [Workflow] 전체 빌드 흐름 정의
│   │
│   ├── skills/
│   │   ├── check-environment.md    ← [Skill] 환경 검증
│   │   ├── patch-build-proto.md    ← [Skill] grpc-tools → system protoc 패치
│   │   ├── verify-proto-output.md  ← [Skill] src/shared/proto 검증
│   │   ├── verify-generated-output.md ← [Skill] src/generated 검증
│   │   ├── verify-vsix.md          ← [Skill] VSIX 파일 검증
│   │   ├── run-unit-tests.md       ← [Skill] 유닛 테스트 실행/파싱
│   │   └── smoke-test-vsix.md      ← [Skill] VSIX 설치 + 동작 확인
│   │
│   └── test-results/               ← 테스트 결과 자동 저장 (gitignore 권장)
│       ├── last-run.txt
│       └── history.log
│
└── scripts/
    ├── build-cline.ps1             ← [Script] 전체 빌드 자동화 (메인)
    ├── check-env.ps1               ← [Script] 환경 검증만 독립 실행
    └── patch-build-proto.ps1       ← [Script] 패치만 독립 실행
```

---

## 사용 방법

### A. Claude Code에서 실행 (권장)

```bash
# Claude Code 시작
claude

# 전체 빌드
"cline 빌드해줘"

# 특정 단계만
"환경 체크 해줘"
"build-proto.mjs 패치해줘"
"proto 생성 결과 확인해줘"
```

### B. PowerShell 스크립트 직접 실행

```powershell
# 전체 빌드 + 테스트
.\scripts\build-cline.ps1

# 테스트 생략
.\scripts\build-cline.ps1 -SkipTests

# 의존성 재설치 생략 (빠른 재빌드)
.\scripts\build-cline.ps1 -SkipInstall

# Smoke Test 생략
.\scripts\build-cline.ps1 -SkipSmokeTest

# 환경 검증만
.\scripts\check-env.ps1

# 패치만
.\scripts\patch-build-proto.ps1
```

---

## 레이어 설명

| 레이어 | 파일 위치 | 역할 |
|--------|-----------|------|
| **Rules** | `CLAUDE.md`, `.claude/rules/` | Claude가 항상 지켜야 할 불변 제약. 에이전트 판단 개입 불가 구역 |
| **Workflow** | `.claude/workflows/` | 빌드 태스크의 순서, 조건 분기, 체크포인트 정의 |
| **Skills** | `.claude/skills/` | 재사용 가능한 단위 능력. Workflow가 호출하거나 독립 실행 가능 |
| **Scripts** | `scripts/*.ps1` | 실제 실행 가능한 PowerShell 코드. CI나 수동 실행에 사용 |

### Rules vs Workflow vs Skills 선택 기준

```
"절대 하면 안 되는 것"  → Rules
"어떤 순서로 할 것"     → Workflow
"어떻게 할 것 (재사용)" → Skills
"실제로 실행"           → Scripts
```

---

## .gitignore 추가 권장

```gitignore
.claude/test-results/
```

---

## 빠른 문제 해결

| 증상 | 해결 |
|------|------|
| `protoc: command not found` | `.\scripts\check-env.ps1` 실행 후 설치 가이드 확인 |
| `src/shared/proto` 비어있음 | Step 3 재실행 (protoc 명령 직접 실행) |
| `src/generated` 없음 | `.\scripts\patch-build-proto.ps1` → `npm run protos` |
| TypeScript 에러 | Step 3 → 5 순서로 재실행 |
| VSIX 크기 < 1MB | `npm run package` 재실행 |
