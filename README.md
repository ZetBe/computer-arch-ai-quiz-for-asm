# Computer Architecture Quiz AI Generator and AI Response Validation Program

This project is an Assembly-first Computer Architecture quiz prompt generator and AI response validator.

The project was originally shaped around 8086/DOS-style Assembly, but the current version has been converted to a more practical **64-bit Windows NASM** implementation. The core logic is still Assembly. The external AI call remains outside Assembly through a Gemini bridge script.

## 한국어 실행 가이드

이 프로젝트를 다른 사람에게 그대로 공유한다면, Windows 기준으로 아래 순서대로 실행하면 됩니다.

### 1. 필요한 프로그램 설치

먼저 아래 프로그램이 필요합니다.

- VS Code
- Docker Desktop
- Python 3
- Gemini API key

Docker Desktop은 `main.asm`을 Windows용 `main.exe`로 빌드할 때 사용합니다. Python 3는 `gemini_bridge.py`가 Gemini API를 호출할 때 사용합니다.

### 2. 프로젝트 폴더 열기

프로젝트 폴더를 받은 뒤 VS Code에서 이 폴더를 엽니다.

```powershell
cd C:\computer-arch-ai-quiz-for-asm
code .
```

폴더 이름은 달라도 괜찮지만, PowerShell 명령은 반드시 프로젝트 폴더 안에서 실행해야 합니다.

### 3. Gemini API 키 설정

`.env.example` 파일을 복사해서 `.env` 파일을 만듭니다.

```powershell
Copy-Item .env.example .env
```

그 다음 `.env` 파일을 열고 아래 값을 본인의 Gemini API key로 바꿉니다.

```text
GEMINI_API_KEY=YOUR_KEY_HERE
GEMINI_MODEL=gemini-2.5-flash
```

`GEMINI_API_KEY`에는 Google AI Studio에서 만든 API key를 넣어야 합니다. 보통 `AIza`로 시작합니다. `.env` 파일은 개인 API key가 들어가므로 GitHub나 다른 사람에게 공유하면 안 됩니다.

그리고 무료 API key의 경우, 1분당 5번의 요청으로 제한되니 참고 부탁드립니다.


### 4. 빌드하기

Docker Desktop을 먼저 실행한 뒤 PowerShell에서 아래 명령을 실행합니다.

```powershell
powershell -ExecutionPolicy Bypass -File .\build_docker_win64.ps1
```

성공하면 프로젝트 폴더에 `main.exe`가 생성됩니다.

VS Code에서는 아래 task를 실행해도 됩니다.

```text
Terminal > Run Task > Docker: build Windows x64 main.exe
```

### 5. 실행하기

빌드가 끝난 뒤 아래 명령으로 실행합니다.

```powershell
.\main.exe
```

실행 흐름은 다음과 같습니다.

1. 컴퓨터 구조 주제를 입력합니다.
2. Assembly 프로그램이 `quiz_recent.txt`에서 최근 10개 문제의 `QUESTION`과 정답 선택지 문장을 읽습니다.
3. Assembly 프로그램이 기본 프롬프트와 최근 문제 요약을 합쳐 `prompt.txt`를 생성합니다.
4. Assembly 프로그램이 `gemini_bridge.py`를 실행합니다.
5. Python bridge가 Gemini API만 호출하고 `response.txt`를 생성합니다.
6. Assembly 프로그램이 응답 형식을 검사합니다.
7. Assembly 프로그램이 전체 응답 기록을 `quiz_history.txt`에 저장하고, 최근 요약을 `quiz_recent.txt`에 갱신합니다.
8. 문제와 선택지 A-D만 보여줍니다.
9. 사용자가 정답을 입력하면 채점하고 해설을 보여줍니다.

주제 입력 단계에서 `EXIT`를 입력하거나 정답 입력 단계에서 `X`를 입력하면 종료됩니다.

### 6. 자주 나는 오류

- `Docker image build failed`가 나오면 Docker Desktop이 켜져 있는지 확인합니다.
- `GEMINI_API_KEY environment variable is missing`이 나오면 `.env` 파일이 있는지, API key를 제대로 넣었는지 확인합니다.
- `GEMINI_API_KEY does not look like a Google API key`가 나오면 OAuth token이나 client secret이 아니라 Google AI Studio의 Gemini API key를 넣었는지 확인합니다.
- `SERVICE_DISABLED`가 나오면 Google Cloud 프로젝트에서 Gemini API 또는 Generative Language API를 Enable 해야 합니다.
- Python 실행 오류가 나오면 위의 `Python 경로 확인` 단계로 돌아가 Python 경로를 확인합니다.

### 7. 문제 기록 저장 방식

히스토리 관리는 Python이 아니라 Assembly 프로그램이 처리합니다.

- `quiz_history.txt`: 유효한 Gemini 응답 전체를 계속 누적 저장합니다.
- `quiz_recent.txt`: AI에게 다시 보여줄 최근 10개 `QUESTION`과 정답 선택지 문장 요약만 유지합니다.
- `prompt.txt`: 기본 문제 생성 요청에 `quiz_recent.txt` 내용을 덧붙인 실제 Gemini 입력입니다.

이 방식에서는 Python bridge가 이전 문제 기록을 읽거나 해석하지 않습니다. Python bridge는 `prompt.txt`를 Gemini API로 보내고 `response.txt`를 저장하는 API 연결 역할만 합니다.

`quiz_history.txt`와 `quiz_recent.txt`는 실행 중 자동 생성되는 개인 기록 파일이므로 Git에 올리지 않도록 `.gitignore`에 포함되어 있습니다. 히스토리를 초기화하고 싶다면 프로그램을 종료한 뒤 두 파일을 삭제하면 됩니다.

## Architecture

The project uses an `Assembly core + external AI bridge` design:

1. `main.exe`, written in x86-64 Assembly, reads recent quiz summaries from `quiz_recent.txt`.
2. `main.exe` creates `prompt.txt`, including only the latest 10 saved `QUESTION` lines and full correct answer choice text.
3. `gemini_bridge.py` sends `prompt.txt` to Gemini and saves Gemini's output as `response.txt`.
4. `main.exe` reads `response.txt`, validates the required quiz labels, and saves history to `quiz_history.txt` and `quiz_recent.txt`.
5. `main.exe` shows only the question/options, accepts a student answer, grades it, and reveals the explanation at the correct time.

## Project Structure

- [main.asm](/c:/computer-arch-ai-quiz-for-asm/main.asm)
  Main NASM x86-64 Windows Assembly source code.
- [build_win64.ps1](/c:/computer-arch-ai-quiz-for-asm/build_win64.ps1)
  PowerShell build script for assembling and linking `main.exe`.
- [build_docker_win64.ps1](/c:/computer-arch-ai-quiz-for-asm/build_docker_win64.ps1)
  Docker-based build script that creates `main.exe` without installing local GCC.
- [Dockerfile.win64](/c:/computer-arch-ai-quiz-for-asm/Dockerfile.win64)
  Docker image definition with NASM and MinGW-w64 cross compiler.
- [.dockerignore](/c:/computer-arch-ai-quiz-for-asm/.dockerignore)
  Keeps generated files out of the Docker build context.
- [gemini_bridge.py](/c:/computer-arch-ai-quiz-for-asm/gemini_bridge.py)
  Python Gemini bridge that generates `response.txt`.
- [gemini_bridge.ps1](/c:/computer-arch-ai-quiz-for-asm/gemini_bridge.ps1)
  Optional legacy PowerShell Gemini bridge.
- [VS_CODE_GUIDE_KO.md](/c:/computer-arch-ai-quiz-for-asm/VS_CODE_GUIDE_KO.md)
  Korean VS Code setup and run guide.
- [.vscode/tasks.json](/c:/computer-arch-ai-quiz-for-asm/.vscode/tasks.json)
  VS Code build and run tasks.
- [sample_prompt.txt](/c:/computer-arch-ai-quiz-for-asm/sample_prompt.txt)
  Example generated prompt.
- [sample_response_valid.txt](/c:/computer-arch-ai-quiz-for-asm/sample_response_valid.txt)
  Example valid AI response.
- [sample_response_invalid.txt](/c:/computer-arch-ai-quiz-for-asm/sample_response_invalid.txt)
  Example invalid AI response.
- [report_outline.md](/c:/computer-arch-ai-quiz-for-asm/report_outline.md)
  English report outline.

## Why 64-bit?

For a larger project, 64-bit Assembly is more practical than 8086 Assembly because:

- it runs as a normal modern Windows console program;
- it can be built from VS Code using NASM and a standard linker;
- it avoids DOSBox/EMU8086 runtime limitations;
- it still keeps the main project logic in Assembly.

This version uses the C runtime from Assembly for console I/O, file I/O, and string helper functions such as `strlen` and `strstr`. The menu logic, prompt generation flow, response file loading, and validation decisions remain in Assembly.

## Requirements

- VS Code
- NASM
- MinGW-w64 GCC, recommended through MSYS2 UCRT64
- PowerShell
- Python 3, for `gemini_bridge.py`
- Optional: Docker Desktop, if you do not want to install GCC locally

Recommended MSYS2 package:

```bash
pacman -S mingw-w64-ucrt-x86_64-gcc
```

After installing MSYS2 UCRT64 GCC, add this folder to Windows `PATH` if needed:

```text
C:\msys64\ucrt64\bin
```

## Build

### Option 1. Docker NASM + Docker MinGW-w64 GCC

This is the recommended workflow for this project because it avoids local GCC setup.

Start Docker Desktop first, then run:

```powershell
powershell -ExecutionPolicy Bypass -File .\build_docker_win64.ps1
```

The Docker build script runs these steps inside a Linux container:

```bash
nasm -f win64 main.asm -o main.obj
x86_64-w64-mingw32-gcc main.obj -o main.exe -static
```

The output file `main.exe` is created in the project folder on Windows.

### Option 2. Local NASM + Local GCC

In PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File .\build_win64.ps1
```

The script runs:

```powershell
nasm -f win64 main.asm -o main.obj
gcc main.obj -o main.exe
```

If `gcc` is not installed, the script still checks the NASM assembly step and then prints the missing linker instruction.

## Run

After a successful build:

```powershell
.\main.exe
```

The program now runs in guided quiz mode:

1. Enter a Computer Architecture topic.
2. Assembly reads the latest 10 `QUESTION` summaries and full correct answer choice text from `quiz_recent.txt`.
3. Assembly creates `prompt.txt`.
4. Assembly launches the Gemini bridge.
5. Gemini writes `response.txt`.
6. Assembly validates the response format and label order.
7. Assembly appends the full response to `quiz_history.txt` and refreshes `quiz_recent.txt`.
8. Assembly displays only `QUESTION:` through `D:`.
9. User enters `A`, `B`, `C`, or `D`.
10. Assembly checks the answer.
11. If correct, Assembly shows the explanation.
12. If incorrect, the user can retry, reveal the answer/explanation, regenerate, choose a new topic, or exit.

Type `EXIT` as the topic or `X` at the answer prompt to quit.

## Gemini Bridge

In normal use, `main.exe` prepares `prompt.txt` with recent-history context, then launches the Python bridge automatically.

For manual testing, you can still run the bridge directly after `prompt.txt` exists:

Create a Gemini API key in Google AI Studio. When creating the key, select the same Google Cloud project used for this assignment. The key should usually start with `AIza`.

Then set your Gemini API key as an environment variable:

```powershell
$env:GEMINI_API_KEY="YOUR_KEY_HERE"
```

Run the Python bridge manually:

```powershell
& "$env:LOCALAPPDATA\Python\bin\python.exe" .\gemini_bridge.py
```

This creates `response.txt`. History handling still belongs to the Assembly program; the Python bridge only performs the API request.

You can also store these values in a local `.env` file:

```text
GEMINI_API_KEY=YOUR_KEY_HERE
GEMINI_MODEL=gemini-2.5-flash-lite
```

The `.env` file is ignored by Git.

If the bridge prints `403 Forbidden` with `SERVICE_DISABLED`, the request format is valid but the Gemini API is disabled for the Google Cloud project connected to the API key. Enable Gemini API in Google Developers Console, then retry after a few minutes.

For local API-key testing, OAuth consent screen setup is not required. The recommended path is Google AI Studio > Create API key > select the current Google Cloud project. In Google Cloud Console, make sure the key allows `Generative Language API` / Gemini API access. If the key is restricted only to another API such as Agent Platform API, Gemini `generateContent` calls can fail.

If the bridge prints `401 Unauthorized` with `ACCESS_TOKEN_TYPE_UNSUPPORTED`, the value in `GEMINI_API_KEY` is probably not the API key expected by the Gemini REST endpoint. Create/copy a Gemini API key from Google AI Studio while selecting the current Cloud project. It usually starts with `AIza`.

You can select a different Gemini model with:

```powershell
$env:GEMINI_MODEL="gemini-2.0-flash"
```

## Required AI Response Format

The Assembly validator checks that `response.txt` contains all required labels in the correct order:

```text
QUESTION: ...
A: ...
B: ...
C: ...
D: ...
ANSWER: ...
EXPLANATION: ...
```

If any label is missing, the program prints:

```text
Invalid AI response format. Please regenerate the response.
```

If all labels exist, the program prints:

```text
Valid AI response format.
```

## Implementation Notes

- `main.asm` is NASM x86-64 Windows Assembly.
- The build target is `main.exe`, not `main.com`.
- Do not use `nasm -f elf64` on Windows unless you are intentionally building for Linux/WSL.
- Do not use `nasm -f bin`; that was for the old 16-bit `.COM` version.
- The Assembly core calls C runtime functions such as `printf`, `scanf`, `fopen`, `fread`, `fwrite`, `fclose`, `strlen`, and `strstr`.
- The Gemini API key is never stored in Assembly code.
- The Python bridge does not manage quiz history; Assembly owns `quiz_history.txt`, `quiz_recent.txt`, prompt generation, response validation, grading, and history updates.

## Validation Logic

The validator loads `response.txt` into a fixed buffer and searches for:

- `QUESTION:`
- `A:`
- `B:`
- `C:`
- `D:`
- `ANSWER:`
- `EXPLANATION:`

This validates the response format and protects the quiz flow by hiding `ANSWER:` and `EXPLANATION:` until after grading. It does not deeply validate the academic correctness of the generated quiz.

## References

- MSYS2 package management:
  https://www.msys2.org/docs/package-management/
- MSYS2 `mingw-w64-ucrt-x86_64-gcc` package:
  https://packages.msys2.org/package/mingw-w64-ucrt-x86_64-gcc
- Gemini `generateContent` API:
  https://ai.google.dev/api/generate-content
