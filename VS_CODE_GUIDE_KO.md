# VS Code + NASM 64-bit 실행 가이드

현재 프로젝트는 8086/DOSBox 방식에서 **Windows 64-bit NASM 방식**으로 전환되었습니다.

핵심 구조는 다음과 같습니다.

- VS Code: 코드 편집과 task 실행
- NASM: `main.asm`을 `main.obj`로 assemble
- MinGW-w64 GCC: `main.obj`를 `main.exe`로 link
- Docker: 로컬 GCC 설치 없이 MinGW-w64 GCC를 컨테이너에서 실행
- Python Gemini bridge: `prompt.txt`를 Gemini에 보내고 `response.txt` 생성
- Assembly core: 메뉴, 프롬프트 생성, 최근 문제 요약 관리, 히스토리 저장, 파일 읽기, 응답 형식 검증 담당

## 1. 왜 8086에서 64-bit로 바꾸나요?

8086 기반은 학습용으로 좋지만, 프로젝트가 커지면 제약이 많습니다.

- DOSBox 또는 EMU8086이 필요합니다.
- 파일 처리와 문자열 처리가 제한적입니다.
- 현대 Windows에서 바로 실행하기 어렵습니다.
- AI bridge와 함께 시연할 때 실행 흐름이 복잡해집니다.

64-bit로 바꾸면 `main.exe`를 Windows 콘솔 프로그램처럼 실행할 수 있어서 프로젝트 시연이 훨씬 자연스러워집니다.

## 2. 설치해야 하는 것

필수:

- VS Code
- NASM
- Python 3
- MSYS2 UCRT64 GCC 또는 Docker Desktop

추천 VS Code 확장:

- `x86 and x86_64 Assembly`

현재 이 PC에는 NASM과 Docker 명령은 잡혀 있지만 `gcc`가 PATH에 없습니다. 그래서 로컬 GCC 대신 Docker 빌드를 사용하는 방법이 잘 맞습니다. Gemini bridge를 Python으로 실행하려면 Python 3도 설치되어 있어야 합니다.

## 3. 방법 A: Docker로 빌드하기

Docker Desktop을 먼저 실행합니다.

그 다음 PowerShell에서:

```powershell
powershell -ExecutionPolicy Bypass -File .\build_docker_win64.ps1
```

또는 VS Code에서:

```text
Terminal > Run Task > Docker: build Windows x64 main.exe
```

Docker 안에서는 다음 명령이 실행됩니다.

```bash
nasm -f win64 main.asm -o main.obj
x86_64-w64-mingw32-gcc main.obj -o main.exe -static
```

결과물인 `main.exe`는 Windows 프로젝트 폴더에 생성됩니다.

## 4. VS Code에서 Docker 빌드하기

현재 VS Code의 기본 빌드는 Docker 방식으로 설정되어 있습니다.

VS Code에서 프로젝트 폴더를 열고:

```text
Ctrl + Shift + B
```

그러면 기본 task인 `Docker: build Windows x64 main.exe`가 실행됩니다.

직접 task를 선택하려면:

```text
Terminal > Run Task > Docker: build Windows x64 main.exe
```

## 5. 방법 B: MSYS2로 GCC 설치하기

Docker를 쓰지 않고 로컬에 GCC를 설치하고 싶다면 MSYS2를 설치한 뒤 `UCRT64` 터미널에서 다음 명령을 실행합니다.

```bash
pacman -S mingw-w64-ucrt-x86_64-gcc
```

설치 후 Windows 환경 변수 `PATH`에 아래 경로를 추가합니다.

```text
C:\msys64\ucrt64\bin
```

PowerShell 또는 VS Code를 다시 열고 확인합니다.

```powershell
gcc --version
```

## 6. 로컬 GCC 방식으로 빌드하기

로컬 GCC를 설치했다면 VS Code에서 다음 task를 사용할 수 있습니다.

```text
Terminal > Run Task > Windows x64: build main.exe
```

로컬 GCC 방식의 빌드 흐름은 다음과 같습니다.

```powershell
nasm -f win64 main.asm -o main.obj
gcc main.obj -o main.exe
```

직접 PowerShell에서 실행해도 됩니다.

```powershell
powershell -ExecutionPolicy Bypass -File .\build_win64.ps1
```

## 7. 실행하기

빌드가 성공하면:

```powershell
.\main.exe
```

프로그램 메뉴:

현재 프로그램은 메뉴형이 아니라 guided quiz mode로 실행됩니다.

흐름:

1. 단어 또는 주제 입력
2. Assembly가 `quiz_recent.txt`에서 최근 10개 문제의 `QUESTION`과 정답 선택지 문장 요약을 읽음
3. Assembly가 기본 프롬프트와 최근 문제 요약을 합쳐 `prompt.txt` 생성
4. Assembly가 `gemini_bridge.py` 실행
5. Python bridge가 Gemini API만 호출하고 `response.txt` 생성
6. Assembly가 응답 형식과 라벨 순서 검증
7. Assembly가 전체 응답 기록을 `quiz_history.txt`에 저장하고 `quiz_recent.txt` 갱신
8. Assembly가 문제와 A-D 선택지만 표시
9. 사용자가 정답 입력
10. 정답이면 해설 표시
11. 오답이면 다시 풀기, 정답/해설 보기, 같은 주제로 재생성, 새 주제 입력, 종료 중 선택

주제 입력 단계에서 `EXIT`를 입력하거나 정답 입력 단계에서 `X`를 입력하면 종료됩니다.

## 8. Gemini bridge 사용하기

일반 실행에서는 `main.exe`가 `prompt.txt` 생성 후 자동으로 `gemini_bridge.py`를 실행합니다.

그 다음 Google AI Studio에서 Gemini API 키를 생성합니다. API 키 만들기에서 현재 Google Cloud 프로젝트를 선택하면 이 프로젝트에 연결된 `AIza...` 형태의 키가 생성됩니다.

PowerShell에서 Gemini API 키를 환경 변수로 설정하거나 `.env` 파일을 사용합니다.

```powershell
$env:GEMINI_API_KEY="YOUR_KEY_HERE"
```

.env 파일 예시:

```text
GEMINI_API_KEY=YOUR_KEY_HERE
GEMINI_MODEL=gemini-2.5-flash-lite
```

수동 테스트용 bridge 실행:

```powershell
& "$env:LOCALAPPDATA\Python\bin\python.exe" .\gemini_bridge.py
```

성공하면 `response.txt`가 생성됩니다. guided quiz mode에서는 이 과정을 Assembly 프로그램이 자동으로 호출합니다.

만약 `403 Forbidden`과 `SERVICE_DISABLED`가 나오면 요청 형식 문제는 해결된 상태입니다. 해당 API 키가 연결된 Google Cloud 프로젝트에서 Gemini API가 꺼져 있다는 뜻이므로, 에러 메시지에 표시된 Google Developers Console 링크에서 Gemini API를 Enable 해야 합니다.

## 9. Google Cloud에서 확인할 것

현재 방식은 OAuth 로그인이 아니라 API key 방식입니다. 따라서 `OAuth 동의 화면 구성`은 지금 프로젝트 실행에 필수는 아닙니다.

Google Cloud Console에서 확인할 항목:

1. 프로젝트가 올바른지 확인합니다.
   현재 선택된 프로젝트가 `.env`에 넣은 API key가 속한 프로젝트와 같아야 합니다.

2. `API 및 서비스 > 라이브러리`로 이동합니다.
   `Generative Language API` 또는 `Gemini API`를 검색한 뒤 Enable 합니다.

3. API 키는 Google AI Studio에서 만드는 방법을 권장합니다.
   `Create API key`에서 현재 Google Cloud 프로젝트를 선택하면 이 프로젝트에 연결된 Gemini API key가 생성됩니다.

4. Google Cloud Console의 `API 및 서비스 > 사용자 인증 정보`로 이동합니다.
   사용하는 API 키를 클릭합니다.

5. API 제한사항을 확인합니다.
   스크린샷처럼 `Agent Platform API`만 허용되어 있으면 Gemini 호출이 막힐 수 있습니다. 테스트 중에는 `API 제한사항 없음`으로 두거나, 제한을 유지하려면 `Generative Language API`를 허용 목록에 추가합니다.

6. 애플리케이션 제한사항을 확인합니다.
   로컬 PowerShell에서 실행하는 테스트라면 처음에는 `없음`으로 두는 것이 가장 단순합니다.

7. `.env`의 값을 확인합니다.
   `GEMINI_API_KEY`에는 Google AI Studio에서 현재 프로젝트를 선택해 만든 실제 API key가 들어가야 합니다.
   이 키는 보통 `AIza`로 시작합니다. OAuth access token, service account token, OAuth client secret을 넣으면 안 됩니다.

8. Enable 직후에는 몇 분 기다린 뒤 다시 실행합니다.

다시 테스트:

```powershell
& "$env:LOCALAPPDATA\Python\bin\python.exe" .\gemini_bridge.py
```

`401 Unauthorized`와 `ACCESS_TOKEN_TYPE_UNSUPPORTED`가 나오면 인증값 종류가 잘못된 것입니다. Google AI Studio에서 현재 Cloud 프로젝트를 선택해 새 API key를 만들고 `.env`의 `GEMINI_API_KEY`를 그 값으로 바꾸세요.

## 10. 주의할 점

이제 이 프로젝트에서는 아래 명령을 사용하지 않습니다.

```powershell
nasm -f bin main.asm -o main.com
```

이 명령은 16-bit DOS `.COM` 파일용입니다.

Windows 64-bit 버전에서는 아래 명령을 사용합니다.

```powershell
nasm -f win64 main.asm -o main.obj
gcc main.obj -o main.exe
```

`nasm -f elf64`는 Linux/WSL용 64-bit object를 만들 때 사용하는 형식입니다. Windows `.exe`를 만들려면 `win64` 형식이 맞습니다.

## 11. 현재 상태

- `main.asm`은 Windows x64 NASM 코드로 전환되었습니다.
- `nasm -f win64 main.asm -o main.obj`는 성공합니다.
- 이 PC에서는 아직 로컬 `gcc`가 없어서 로컬 링크 단계는 설치 후 진행해야 합니다.
- Docker 빌드 방식으로 `main.exe` 생성이 성공했습니다.
- Gemini API 호출만 Assembly가 직접 구현하지 않고 `gemini_bridge.py`를 실행하는 방식으로 처리합니다.
- Assembly core는 프롬프트 생성, 최근 문제 요약 관리, 히스토리 저장, 형식 검증, 정답 입력, 채점, 해설 표시 흐름을 담당합니다.
