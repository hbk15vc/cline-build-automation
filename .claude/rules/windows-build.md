---
name: windows-build
description: Windows 환경에서 Cline 빌드 시 적용되는 플랫폼 특화 규칙
applies_to: all
---

# Windows 빌드 규칙

## 환경 전제 조건

| 항목 | 요구사항 |
|------|----------|
| OS | Windows 10/11 (PowerShell 5.1 이상) |
| Node | v20.x (정확히 맞출 것, v18/v22 미검증) |
| npm | v10.x 이상 |
| protoc | 시스템 PATH에 등록된 Google 공식 protoc (v27.x 권장) |
| vsce | `npm install -g @vscode/vsce` |

## protoc 경로 규칙

```
허용: C:\protoc\bin\protoc.exe  (PATH 등록 후 protoc 으로 호출)
금지: .\node_modules\grpc-tools\bin\protoc.exe
```

protoc 버전 확인:
```powershell
protoc --version
# 출력 예: libprotoc 27.x
```

## PowerShell 실행 정책

스크립트 실행 전 확인:
```powershell
Get-ExecutionPolicy
# Restricted 이면 아래 실행
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

## 경로 길이 제한

Windows 기본 MAX_PATH(260자) 초과 가능성 있음.
레지스트리 또는 그룹 정책으로 Long Path 활성화 권장:
```
HKLM\SYSTEM\CurrentControlSet\Control\FileSystem\LongPathsEnabled = 1
```
또는:
```powershell
New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" `
  -Name "LongPathsEnabled" -Value 1 -PropertyType DWORD -Force
```

## npx protoc 호출 형식 (PowerShell)

```powershell
npx protoc `
  --proto_path=proto `
  --plugin=protoc-gen-ts_proto=.\node_modules\.bin\protoc-gen-ts_proto.cmd `
  --ts_proto_out=src\shared\proto `
  --ts_proto_opt=env=both,esModuleInterop=true,outputServices=generic-definitions,outputIndex=true,useOptionals=none,useDate=false `
  proto\cline\*.proto proto\host\*.proto
```

백틱(`` ` ``) 줄 이음 사용. `\` 줄 이음(bash 방식) 사용 금지.

## 출력 경로 검증

빌드 후 아래 경로들이 존재해야 정상:
```
src\shared\proto\index.ts
src\shared\proto\index.cline.ts
src\shared\proto\cline\         (디렉토리)
src\shared\proto\host\          (디렉토리)
src\generated\                  (디렉토리)
dist\                           (디렉토리)
out\                            (디렉토리)
webview-ui\build\               (디렉토리)
*.vsix                          (파일)
```
