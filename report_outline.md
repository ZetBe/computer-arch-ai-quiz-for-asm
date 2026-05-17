# Report Outline

## 1. Title

Computer Architecture Quiz AI Generator and AI Response Validation Program

## 2. Main Idea

- Build an Assembly-based quiz prompt generator and AI response validator.
- Use a modern 64-bit Assembly core instead of an 8086/DOS-only implementation.
- Separate AI communication into an external Gemini bridge so the main project logic remains in Assembly.
- Demonstrate how low-level Assembly logic can control a modern AI-assisted workflow.

## 3. Project Goals

- Implement the main program logic in NASM x86-64 Assembly.
- Generate a structured quiz prompt for a selected Computer Architecture topic.
- Read an AI-generated response from `response.txt`.
- Validate whether the response follows the required quiz format.
- Keep the API key and AI request logic outside the Assembly core.
- Provide a practical VS Code build and run workflow.

## 4. Design and Methodology

- Describe the `Assembly core + external AI bridge` architecture.
- Explain why the project was converted from 8086/DOS style to Windows 64-bit NASM.
- Show the system workflow:
  1. User enters a Computer Architecture topic.
  2. Assembly program creates `prompt.txt`.
  3. Assembly launches the Gemini bridge.
  4. Gemini bridge saves the AI output as `response.txt`.
  5. Assembly validates `response.txt`.
  6. Assembly displays only the question and choices.
  7. User enters an answer.
  8. Assembly grades the answer and shows explanation when appropriate.
- Explain that the Assembly core uses C runtime calls for practical 64-bit console and file I/O.

## 5. Implementation Explanation

- Explain the menu-driven program structure.
- Explain topic input and prompt file generation.
- Explain how `response.txt` is loaded into memory.
- Explain how required labels are checked using string search and label order validation.
- Explain how `ANSWER:` and `EXPLANATION:` are hidden until grading.
- Explain the retry, regenerate, new-topic, and exit options.
- Explain how the Gemini bridge is separated from the Assembly core.
- Explain why the Gemini API key is stored as an environment variable.

## 6. Code Explanation

- Explain the data section:
  - menu strings
  - file names
  - prompt template strings
  - required validation labels
  - topic and response buffers
- Explain the main Assembly routines:
  - `main`
  - `generate_prompt`
  - `load_response_file`
  - `contains_pattern`
  - `validate_response`
  - `view_response`
  - `write_c_string`
- Explain the external helper:
  - `gemini_bridge.ps1`
  - reads `prompt.txt`
  - calls Gemini `generateContent`
  - writes `response.txt`

## 7. Build and Execution

- Explain the build tools:
  - NASM assembles `main.asm` into `main.obj`.
  - MinGW-w64 GCC links `main.obj` into `main.exe`.
  - Docker can provide NASM and MinGW-w64 without local GCC installation.
  - VS Code tasks automate the Docker build process.
- Include the main build commands:

```powershell
powershell -ExecutionPolicy Bypass -File .\build_docker_win64.ps1
```

- Include the run command:

```powershell
.\main.exe
```

## 8. Results and Screenshots

- Screenshot of successful build in VS Code
- Screenshot of the main menu
- Screenshot of topic input
- Screenshot showing generated `prompt.txt`
- Screenshot showing Gemini bridge generating `response.txt`
- Screenshot showing valid response result
- Screenshot showing invalid response result
- Screenshot showing the view-response menu option

## 9. Tools and Software Used

- VS Code
- NASM
- Docker Desktop
- MinGW-w64 GCC inside Docker
- PowerShell
- Gemini API
- GitHub reference examples for Assembly and project structure

## 10. Key Findings and Benefits

- 64-bit Assembly is more practical for a larger modern course project than 8086-only Assembly.
- The project still satisfies the Assembly-focused requirement because the main program logic is written in Assembly.
- Separating the Gemini bridge from the Assembly core keeps the architecture clean and secure.
- File-based communication makes the system easy to test and explain.
- The validation step improves reliability by rejecting malformed AI responses.

## 11. Limitations

- The validator checks format labels, not full semantic correctness.
- The response buffer has a fixed maximum size.
- The Gemini bridge depends on internet access and a valid API key.
- The Assembly core uses C runtime functions for practical I/O instead of direct OS syscalls.

## 12. Future Improvements

- Validate that `ANSWER:` contains only `A`, `B`, `C`, or `D`.
- Add support for multiple generated questions.
- Add a student quiz-taking mode with score calculation.
- Save valid quiz results into a history file.
- Add stronger parsing for question and option sections.
- Add automated test response files for validation demos.

## 13. Conclusion

- Summarize how the project combines low-level Assembly programming with a modern AI workflow.
- Emphasize that the Assembly core handles the main logic: menu, prompt generation, file processing, and validation.
- Conclude that the 64-bit design is more scalable and practical than the original 8086-only direction.
