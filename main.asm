; ============================================================
; Computer Architecture Quiz AI Generator and Validator
; NASM x86-64 Windows version
;
; Build:
;   powershell -ExecutionPolicy Bypass -File .\build_docker_win64.ps1
;
; Run:
;   .\main.exe
;
; Design:
;   The core quiz flow is Assembly:
;   topic input -> prompt file -> Gemini bridge -> response validation
;   -> question-only display -> answer input -> grading -> explanation.
; ============================================================

bits 64
default rel

global main

extern printf
extern scanf
extern fopen
extern fclose
extern fwrite
extern fread
extern strlen
extern strstr
extern system

%macro CALL 1
    sub rsp, 40
    call %1
    add rsp, 40
%endmacro

section .text

main:
    lea rcx, [welcomeMsg]
    CALL printf

.new_topic:
    CALL ask_topic
    test eax, eax
    jz .exit

    CALL generate_prompt
    test eax, eax
    jz .new_topic

.same_topic:
    CALL run_gemini_bridge
    test eax, eax
    jz .generation_failed

    CALL load_response_file
    test eax, eax
    jz .response_missing

    CALL validate_loaded_response
    test eax, eax
    jz .invalid_format

    CALL save_quiz_history

    lea rcx, [formatOkMsg]
    CALL printf

    CALL display_question_only

.answer_loop:
    CALL ask_answer
    cmp al, 'X'
    je .exit

    mov [userAnswer], al
    CALL get_correct_answer
    mov [correctAnswer], al

    cmp al, [userAnswer]
    je .correct_answer

    lea rcx, [incorrectMsg]
    CALL printf

.wrong_action:
    lea rcx, [wrongActionMsg]
    CALL printf

    lea rcx, [scanCharFmt]
    lea rdx, [menuChoice]
    CALL scanf

    cmp eax, 1
    jne .exit

    mov al, [menuChoice]
    cmp al, '1'
    je .answer_loop
    cmp al, '2'
    je .show_answer_after_wrong
    cmp al, '3'
    je .same_topic
    cmp al, '4'
    je .new_topic
    cmp al, '5'
    je .exit

    lea rcx, [badOptionMsg]
    CALL printf
    jmp .wrong_action

.show_answer_after_wrong:
    CALL display_answer_and_explanation
    jmp .next_action

.correct_answer:
    lea rcx, [correctMsg]
    CALL printf
    CALL display_explanation_only
    jmp .next_action

.invalid_format:
    lea rcx, [invalidMsg]
    CALL printf
    jmp .regeneration_action

.response_missing:
    lea rcx, [responseMissingMsg]
    CALL printf
    jmp .regeneration_action

.generation_failed:
    lea rcx, [bridgeErrorMsg]
    CALL printf

.regeneration_action:
    lea rcx, [regenerationActionMsg]
    CALL printf

    lea rcx, [scanCharFmt]
    lea rdx, [menuChoice]
    CALL scanf

    cmp eax, 1
    jne .exit

    mov al, [menuChoice]
    cmp al, '1'
    je .same_topic
    cmp al, '2'
    je .new_topic
    cmp al, '3'
    je .exit

    lea rcx, [badOptionMsg]
    CALL printf
    jmp .regeneration_action

.next_action:
    lea rcx, [nextActionMsg]
    CALL printf

    lea rcx, [scanCharFmt]
    lea rdx, [menuChoice]
    CALL scanf

    cmp eax, 1
    jne .exit

    mov al, [menuChoice]
    cmp al, '1'
    je .new_topic
    cmp al, '2'
    je .same_topic
    cmp al, '3'
    je .exit

    lea rcx, [badOptionMsg]
    CALL printf
    jmp .next_action

.exit:
    lea rcx, [exitMsg]
    CALL printf
    xor eax, eax
    ret

; ------------------------------------------------------------
; Ask the user for a topic.
; Output:
;   EAX = 1 if a topic was entered
;   EAX = 0 if the user requested exit or input failed
; ------------------------------------------------------------
ask_topic:
    lea rcx, [topicPromptMsg]
    CALL printf

    lea rcx, [scanLineFmt]
    lea rdx, [topicBuffer]
    CALL scanf

    cmp eax, 1
    jne .failed

    lea rcx, [topicBuffer]
    CALL is_exit_command
    test eax, eax
    jnz .failed

    mov eax, 1
    ret

.failed:
    xor eax, eax
    ret

; ------------------------------------------------------------
; Generate prompt.txt from topicBuffer.
; Output:
;   EAX = 1 on success
;   EAX = 0 on failure
; ------------------------------------------------------------
generate_prompt:
    lea rcx, [promptFileName]
    lea rdx, [writeMode]
    CALL fopen

    test rax, rax
    jz .file_error

    mov [filePtr], rax

    lea rcx, [promptPart1]
    mov rdx, [filePtr]
    CALL write_c_string

    lea rcx, [topicBuffer]
    mov rdx, [filePtr]
    CALL write_c_string

    lea rcx, [promptPart2]
    mov rdx, [filePtr]
    CALL write_c_string

    mov rcx, [filePtr]
    CALL append_recent_history_to_prompt

    mov rcx, [filePtr]
    CALL fclose

    lea rcx, [promptSavedMsg]
    CALL printf

    mov eax, 1
    ret

.file_error:
    lea rcx, [fileErrorMsg]
    CALL printf
    xor eax, eax
    ret

; ------------------------------------------------------------
; Append the recent QUESTION/ANSWER summary to prompt.txt.
; Python only sends prompt.txt to Gemini; Assembly owns history.
; Input:
;   RCX = prompt FILE pointer
; ------------------------------------------------------------
append_recent_history_to_prompt:
    push rbx
    push rsi

    mov rbx, rcx

    CALL load_recent_history
    cmp qword [recentLength], 0
    je .done

    lea rcx, [historyPromptHeader]
    mov rdx, rbx
    CALL write_c_string

    lea rcx, [recentBuffer]
    mov rdx, rbx
    CALL write_c_string

    lea rcx, [historyPromptFooter]
    mov rdx, rbx
    CALL write_c_string

.done:
    pop rsi
    pop rbx
    ret

; ------------------------------------------------------------
; Load quiz_recent.txt into recentBuffer.
; Output:
;   EAX = 1 if loaded
;   EAX = 0 if missing/empty/open failed
; ------------------------------------------------------------
load_recent_history:
    lea rcx, [recentFileName]
    lea rdx, [readMode]
    CALL fopen

    test rax, rax
    jz .missing

    mov [historyFilePtr], rax

    lea rcx, [recentBuffer]
    mov rdx, 1
    mov r8, RECENT_BUFFER_SIZE - 1
    mov r9, [historyFilePtr]
    CALL fread

    mov [recentLength], rax

    lea rdx, [recentBuffer]
    mov byte [rdx + rax], 0

    mov rcx, [historyFilePtr]
    CALL fclose

    cmp qword [recentLength], 0
    je .missing

    mov eax, 1
    ret

.missing:
    mov qword [recentLength], 0
    mov byte [recentBuffer], 0
    xor eax, eax
    ret

; ------------------------------------------------------------
; Save validated quiz data.
; - quiz_history.txt keeps the full generated response history.
; - quiz_recent.txt keeps only recent QUESTION/ANSWER summaries.
; ------------------------------------------------------------
save_quiz_history:
    CALL append_full_history_record
    CALL update_recent_history
    ret

; ------------------------------------------------------------
; Append a full human-readable record to quiz_history.txt.
; ------------------------------------------------------------
append_full_history_record:
    lea rcx, [historyFileName]
    lea rdx, [appendMode]
    CALL fopen

    test rax, rax
    jz .done

    mov [historyFilePtr], rax

    lea rcx, [historyRecordHeader]
    mov rdx, [historyFilePtr]
    CALL write_c_string

    lea rcx, [historyTopicLabel]
    mov rdx, [historyFilePtr]
    CALL write_c_string

    lea rcx, [topicBuffer]
    mov rdx, [historyFilePtr]
    CALL write_c_string

    lea rcx, [newline]
    mov rdx, [historyFilePtr]
    CALL write_c_string

    lea rcx, [historySummaryLabel]
    mov rdx, [historyFilePtr]
    CALL write_c_string

    mov rcx, [historyFilePtr]
    CALL write_question_answer_summary

    lea rcx, [historyResponseLabel]
    mov rdx, [historyFilePtr]
    CALL write_c_string

    lea rcx, [responseBuffer]
    lea rdx, [responseBuffer]
    add rdx, [responseLength]
    mov r8, [historyFilePtr]
    CALL write_range_to_file

    lea rcx, [historyRecordFooter]
    mov rdx, [historyFilePtr]
    CALL write_c_string

    mov rcx, [historyFilePtr]
    CALL fclose

.done:
    ret

; ------------------------------------------------------------
; Rebuild quiz_recent.txt so it contains only the latest 10
; QUESTION/ANSWER summaries, including the current response.
; ------------------------------------------------------------
update_recent_history:
    CALL load_recent_history
    CALL count_recent_questions
    mov [recentQuestionCount], eax

    lea rcx, [recentFileName]
    lea rdx, [writeMode]
    CALL fopen

    test rax, rax
    jz .done

    mov [historyFilePtr], rax

    cmp qword [recentLength], 0
    je .append_current

    mov eax, [recentQuestionCount]
    cmp eax, 9
    jle .keep_all_old

    sub eax, 8
    mov ecx, eax
    CALL find_nth_recent_question
    jmp .write_old_range

.keep_all_old:
    lea rax, [recentBuffer]

.write_old_range:
    mov rcx, rax
    lea rdx, [recentBuffer]
    add rdx, [recentLength]
    mov r8, [historyFilePtr]
    CALL write_range_to_file

.append_current:
    mov rcx, [historyFilePtr]
    CALL write_question_answer_summary

    mov rcx, [historyFilePtr]
    CALL fclose

.done:
    ret

; ------------------------------------------------------------
; Count QUESTION: records in recentBuffer.
; Output:
;   EAX = count
; ------------------------------------------------------------
count_recent_questions:
    push rbx
    push rsi

    xor ebx, ebx
    lea rsi, [recentBuffer]

.loop:
    mov rcx, rsi
    lea rdx, [labelQuestion]
    CALL strstr

    test rax, rax
    jz .done

    inc ebx
    lea rsi, [rax + 1]
    jmp .loop

.done:
    mov eax, ebx
    pop rsi
    pop rbx
    ret

; ------------------------------------------------------------
; Find the Nth QUESTION: record in recentBuffer.
; Input:
;   ECX = 1-based index
; Output:
;   RAX = pointer to that record, or recentBuffer if not found
; ------------------------------------------------------------
find_nth_recent_question:
    push rbx
    push rsi

    mov ebx, ecx
    lea rsi, [recentBuffer]

.loop:
    mov rcx, rsi
    lea rdx, [labelQuestion]
    CALL strstr

    test rax, rax
    jz .not_found

    dec ebx
    jz .found

    lea rsi, [rax + 1]
    jmp .loop

.not_found:
    lea rax, [recentBuffer]

.found:
    pop rsi
    pop rbx
    ret

; ------------------------------------------------------------
; Write QUESTION range and ANSWER line for the current response.
; Input:
;   RCX = FILE pointer
; ------------------------------------------------------------
write_question_answer_summary:
    push rbx
    push rsi

    mov rbx, rcx

    mov rcx, [ptrQuestion]
    mov rdx, [ptrA]
    mov r8, rbx
    CALL write_range_to_file

    lea rcx, [answerLinePrefix]
    mov rdx, rbx
    CALL write_c_string

    CALL get_correct_answer
    mov [answerCharLine], al
    mov byte [answerCharLine + 1], ':'
    mov byte [answerCharLine + 2], ' '
    mov byte [answerCharLine + 3], 0

    lea rcx, [answerCharLine]
    mov rdx, rbx
    CALL write_c_string

    CALL get_correct_answer
    CALL get_answer_choice_range
    test rcx, rcx
    jz .newline_only

    mov r8, rbx
    CALL write_range_to_file

.newline_only:
    lea rcx, [doubleNewline]
    mov rdx, rbx
    CALL write_c_string

    pop rsi
    pop rbx
    ret

; ------------------------------------------------------------
; Return the full answer choice line for the current correct
; answer letter.
; Input:
;   AL = A/B/C/D
; Output:
;   RCX = start pointer
;   RDX = end pointer
; ------------------------------------------------------------
get_answer_choice_range:
    cmp al, 'A'
    je .choice_a
    cmp al, 'B'
    je .choice_b
    cmp al, 'C'
    je .choice_c
    cmp al, 'D'
    je .choice_d

    xor rcx, rcx
    xor rdx, rdx
    ret

.choice_a:
    mov rcx, [ptrA]
    mov rdx, [ptrB]
    ret

.choice_b:
    mov rcx, [ptrB]
    mov rdx, [ptrC]
    ret

.choice_c:
    mov rcx, [ptrC]
    mov rdx, [ptrD]
    ret

.choice_d:
    mov rcx, [ptrD]
    mov rdx, [ptrAnswer]
    ret

; ------------------------------------------------------------
; Write a memory range to an opened file.
; Input:
;   RCX = start pointer
;   RDX = end pointer
;   R8  = FILE pointer
; ------------------------------------------------------------
write_range_to_file:
    push rbx
    push rsi

    mov rbx, rcx
    mov rsi, rdx
    mov r10, r8
    sub rsi, rbx
    jle .done

    mov rcx, rbx
    mov rdx, 1
    mov r8, rsi
    mov r9, r10
    CALL fwrite

.done:
    pop rsi
    pop rbx
    ret

; ------------------------------------------------------------
; Write a null-terminated string to an opened file.
; Input:
;   RCX = address of string
;   RDX = FILE pointer
; ------------------------------------------------------------
write_c_string:
    push rbx
    push rsi

    mov rbx, rcx
    mov rsi, rdx

    mov rcx, rbx
    CALL strlen

    mov rcx, rbx
    mov rdx, 1
    mov r8, rax
    mov r9, rsi
    CALL fwrite

    pop rsi
    pop rbx
    ret

; ------------------------------------------------------------
; Run the external Gemini bridge script.
; Output:
;   EAX = 1 on success
;   EAX = 0 on failure
; ------------------------------------------------------------
run_gemini_bridge:
    lea rcx, [bridgeStartMsg]
    CALL printf

    lea rcx, [bridgeCommand]
    CALL system

    cmp eax, 0
    jne .bridge_error

    lea rcx, [bridgeDoneMsg]
    CALL printf
    mov eax, 1
    ret

.bridge_error:
    xor eax, eax
    ret

; ------------------------------------------------------------
; Load response.txt into responseBuffer.
; Output:
;   EAX = 1 on success
;   EAX = 0 on failure
; ------------------------------------------------------------
load_response_file:
    lea rcx, [responseFileName]
    lea rdx, [readMode]
    CALL fopen

    test rax, rax
    jz .open_error

    mov [filePtr], rax

    lea rcx, [responseBuffer]
    mov rdx, 1
    mov r8, RESPONSE_BUFFER_SIZE - 1
    mov r9, [filePtr]
    CALL fread

    mov [responseLength], rax

    lea rdx, [responseBuffer]
    mov byte [rdx + rax], 0

    mov rcx, [filePtr]
    CALL fclose

    mov eax, 1
    ret

.open_error:
    xor eax, eax
    ret

; ------------------------------------------------------------
; Find a label in responseBuffer.
; Input:
;   RCX = label address
; Output:
;   RAX = pointer if found, 0 if not found
; ------------------------------------------------------------
find_label:
    mov rdx, rcx
    lea rcx, [responseBuffer]
    CALL strstr
    ret

; ------------------------------------------------------------
; Validate required response labels and order.
; Output:
;   EAX = 1 if valid
;   EAX = 0 if invalid
; ------------------------------------------------------------
validate_loaded_response:
    cmp qword [responseLength], 0
    je .invalid

    lea rcx, [labelQuestion]
    CALL find_label
    test rax, rax
    jz .invalid
    mov [ptrQuestion], rax

    lea rcx, [labelA]
    CALL find_label
    test rax, rax
    jz .invalid
    mov [ptrA], rax

    lea rcx, [labelB]
    CALL find_label
    test rax, rax
    jz .invalid
    mov [ptrB], rax

    lea rcx, [labelC]
    CALL find_label
    test rax, rax
    jz .invalid
    mov [ptrC], rax

    lea rcx, [labelD]
    CALL find_label
    test rax, rax
    jz .invalid
    mov [ptrD], rax

    lea rcx, [labelAnswer]
    CALL find_label
    test rax, rax
    jz .invalid
    mov [ptrAnswer], rax

    lea rcx, [labelExplanation]
    CALL find_label
    test rax, rax
    jz .invalid
    mov [ptrExplanation], rax

    mov rax, [ptrQuestion]
    cmp rax, [ptrA]
    jae .invalid
    mov rax, [ptrA]
    cmp rax, [ptrB]
    jae .invalid
    mov rax, [ptrB]
    cmp rax, [ptrC]
    jae .invalid
    mov rax, [ptrC]
    cmp rax, [ptrD]
    jae .invalid
    mov rax, [ptrD]
    cmp rax, [ptrAnswer]
    jae .invalid
    mov rax, [ptrAnswer]
    cmp rax, [ptrExplanation]
    jae .invalid

    CALL get_correct_answer
    cmp al, 'A'
    jb .invalid
    cmp al, 'D'
    ja .invalid

    mov eax, 1
    ret

.invalid:
    xor eax, eax
    ret

; ------------------------------------------------------------
; Print only QUESTION through D, stopping before ANSWER.
; This prevents the answer/explanation from being shown early.
; ------------------------------------------------------------
display_question_only:
    lea rcx, [questionHeaderMsg]
    CALL printf

    mov rcx, [ptrQuestion]
    mov rdx, [ptrAnswer]
    CALL print_range

    lea rcx, [newline]
    CALL printf
    ret

; ------------------------------------------------------------
; Print a memory range as text.
; Input:
;   RCX = start pointer
;   RDX = end pointer
; ------------------------------------------------------------
print_range:
    push rbx
    push rsi

    mov rbx, rcx
    mov rsi, rdx
    sub rsi, rbx
    jle .done

    lea rcx, [rangeFmt]
    mov rdx, rsi
    mov r8, rbx
    CALL printf

.done:
    pop rsi
    pop rbx
    ret

; ------------------------------------------------------------
; Ask for the user's answer.
; Output:
;   AL = A/B/C/D, or X for exit
; ------------------------------------------------------------
ask_answer:
    lea rcx, [answerPromptMsg]
    CALL printf

    lea rcx, [scanCharFmt]
    lea rdx, [answerInput]
    CALL scanf

    cmp eax, 1
    jne .exit_answer

    mov al, [answerInput]
    call to_upper_char

    cmp al, 'X'
    je .done
    cmp al, 'A'
    jb .invalid
    cmp al, 'D'
    ja .invalid
    jmp .done

.invalid:
    lea rcx, [invalidAnswerMsg]
    CALL printf
    jmp ask_answer

.exit_answer:
    mov al, 'X'

.done:
    ret

; ------------------------------------------------------------
; Extract ANSWER: value.
; Output:
;   AL = A/B/C/D, or 0 if not found
; ------------------------------------------------------------
get_correct_answer:
    mov rax, [ptrAnswer]
    test rax, rax
    jnz .have_answer_label

    lea rcx, [labelAnswer]
    CALL find_label
    test rax, rax
    jz .missing

.have_answer_label:
    add rax, ANSWER_LABEL_LEN

.skip_space:
    mov dl, [rax]
    cmp dl, ' '
    je .advance
    cmp dl, 9
    je .advance
    cmp dl, 13
    je .advance
    cmp dl, 10
    je .advance
    jmp .read_char

.advance:
    inc rax
    jmp .skip_space

.read_char:
    mov al, [rax]
    call to_upper_char
    ret

.missing:
    xor eax, eax
    ret

; ------------------------------------------------------------
; Show the answer and explanation after a wrong answer.
; ------------------------------------------------------------
display_answer_and_explanation:
    CALL get_correct_answer
    movzx rdx, al
    lea rcx, [answerRevealFmt]
    CALL printf

    CALL display_explanation_only
    ret

; ------------------------------------------------------------
; Show explanation only. Used after a correct answer.
; ------------------------------------------------------------
display_explanation_only:
    lea rcx, [explanationHeaderMsg]
    CALL printf

    lea rcx, [stringFmt]
    mov rdx, [ptrExplanation]
    CALL printf

    lea rcx, [newline]
    CALL printf
    ret

; ------------------------------------------------------------
; Check whether a string equals "exit" case-insensitively.
; Input:
;   RCX = string
; Output:
;   EAX = 1 if exit
;   EAX = 0 otherwise
; ------------------------------------------------------------
is_exit_command:
    mov al, [rcx]
    call to_lower_char
    cmp al, 'e'
    jne .not_exit

    mov al, [rcx + 1]
    call to_lower_char
    cmp al, 'x'
    jne .not_exit

    mov al, [rcx + 2]
    call to_lower_char
    cmp al, 'i'
    jne .not_exit

    mov al, [rcx + 3]
    call to_lower_char
    cmp al, 't'
    jne .not_exit

    cmp byte [rcx + 4], 0
    jne .not_exit

    mov eax, 1
    ret

.not_exit:
    xor eax, eax
    ret

to_upper_char:
    cmp al, 'a'
    jb .done
    cmp al, 'z'
    ja .done
    sub al, 32
.done:
    ret

to_lower_char:
    cmp al, 'A'
    jb .done
    cmp al, 'Z'
    ja .done
    add al, 32
.done:
    ret

section .data

RESPONSE_BUFFER_SIZE equ 8192
RECENT_BUFFER_SIZE equ 8192
ANSWER_LABEL_LEN equ 7

welcomeMsg db 13,10,'========================================',13,10
           db ' Computer Architecture Quiz AI System',13,10
           db ' Guided Quiz Mode',13,10
           db '========================================',13,10
           db 'Type EXIT as the topic or answer to quit.',13,10,0

topicPromptMsg db 13,10,'1. Enter Computer Architecture topic: ',0
promptSavedMsg db 13,10,'Prompt saved to prompt.txt',13,10,0
bridgeStartMsg db 13,10,'2. Calling Gemini bridge...',13,10,0
bridgeDoneMsg db 'Gemini response saved to response.txt',13,10,0
formatOkMsg db 13,10,'3. AI response format is valid. Answer is hidden until grading.',13,10,0
questionHeaderMsg db 13,10,'----- Quiz Question -----',13,10,0
answerPromptMsg db 13,10,'4. Enter your answer (A/B/C/D, X to exit): ',0
correctMsg db 13,10,'Correct.',13,10,0
incorrectMsg db 13,10,'Incorrect.',13,10,0
explanationHeaderMsg db 13,10,'----- Explanation -----',13,10,0
answerRevealFmt db 13,10,'Correct answer: %c',13,10,0
wrongActionMsg db 13,10,'Choose next action:',13,10
               db '1. Retry this question',13,10
               db '2. Show answer and explanation',13,10
               db '3. Generate another question for same topic',13,10
               db '4. Enter a new topic',13,10
               db '5. Exit',13,10
               db 'Select: ',0
nextActionMsg db 13,10,'Choose next action:',13,10
              db '1. Enter a new topic',13,10
              db '2. Generate another question for same topic',13,10
              db '3. Exit',13,10
              db 'Select: ',0
regenerationActionMsg db 13,10,'Choose next action:',13,10
                      db '1. Regenerate response for same topic',13,10
                      db '2. Enter a new topic',13,10
                      db '3. Exit',13,10
                      db 'Select: ',0
invalidAnswerMsg db 13,10,'Please enter A, B, C, D, or X.',13,10,0
invalidMsg db 13,10,'Invalid AI response format. Please regenerate the response.',13,10,0
fileErrorMsg db 13,10,'File operation error.',13,10,0
responseMissingMsg db 13,10,'response.txt not found or could not be opened.',13,10,0
bridgeErrorMsg db 13,10,'Gemini bridge failed. Check .env, prompt.txt, and network/API settings.',13,10,0
badOptionMsg db 13,10,'Invalid option. Try again.',13,10,0
exitMsg db 13,10,'Program ended.',13,10,0
newline db 13,10,0
doubleNewline db 13,10,13,10,0

scanCharFmt db ' %c',0
scanLineFmt db ' %127[^',13,10,']',0
rangeFmt db '%.*s',0
stringFmt db '%s',0

promptFileName db 'prompt.txt',0
responseFileName db 'response.txt',0
historyFileName db 'quiz_history.txt',0
recentFileName db 'quiz_recent.txt',0
writeMode db 'wb',0
readMode db 'rb',0
appendMode db 'ab',0
bridgeCommand db '"%LOCALAPPDATA%\Python\bin\python.exe" .\gemini_bridge.py',0

promptPart1 db 'Generate one multiple-choice Computer Architecture quiz question about this topic: ',0
promptPart2 db 13,10,13,10
            db 'Return the answer using EXACTLY this format and labels:',13,10
            db 'QUESTION: ...',13,10
            db 'A: ...',13,10
            db 'B: ...',13,10
            db 'C: ...',13,10
            db 'D: ...',13,10
            db 'ANSWER: ...',13,10
            db 'EXPLANATION: ...',13,10
            db 13,10
            db 'Rules:',13,10
            db '- Only one question.',13,10
            db '- Four answer choices only.',13,10
            db '- ANSWER must be one option letter: A, B, C, or D.',13,10
            db '- Do not reveal the answer inside QUESTION or answer choices.',13,10
            db '- EXPLANATION must be short and clear.',13,10
            db '- Do not add extra headings or extra text.',13,10,0

historyPromptHeader db 13,10
                    db 'Recent generated quizzes to avoid repeating:',13,10,0
historyPromptFooter db 13,10
                    db 'Generate a new question that is meaningfully different from the recent questions above.',13,10
                    db 'Do not copy their wording, answer choice structure, or exact concept focus.',13,10,0

historyRecordHeader db 13,10,'----- QUIZ HISTORY RECORD -----',13,10,0
historyTopicLabel db 'TOPIC: ',0
historySummaryLabel db 'SUMMARY:',13,10,0
historyResponseLabel db 'FULL_RESPONSE:',13,10,0
historyRecordFooter db 13,10,'----- END RECORD -----',13,10,0
answerLinePrefix db 'ANSWER: ',0

labelQuestion db 'QUESTION:',0
labelA db 'A:',0
labelB db 'B:',0
labelC db 'C:',0
labelD db 'D:',0
labelAnswer db 'ANSWER:',0
labelExplanation db 'EXPLANATION:',0

section .bss

menuChoice resb 1
answerInput resb 1
userAnswer resb 1
correctAnswer resb 1
topicBuffer resb 128
responseBuffer resb RESPONSE_BUFFER_SIZE
recentBuffer resb RECENT_BUFFER_SIZE
responseLength resq 1
recentLength resq 1
filePtr resq 1
historyFilePtr resq 1
recentQuestionCount resd 1
answerCharLine resb 4
ptrQuestion resq 1
ptrA resq 1
ptrB resq 1
ptrC resq 1
ptrD resq 1
ptrAnswer resq 1
ptrExplanation resq 1
