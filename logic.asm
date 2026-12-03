INCLUDE Irvine32.inc
INCLUDE bomb.inc

.data
; Shared variables exported via EXTERNDEF in bomb.inc
wireCount   BYTE ?
wireColors  BYTE  MAX_WIRES DUP(?)
wireCut     BYTE  MAX_WIRES DUP(?)
bombCode    WORD ?
strikes     BYTE ?

; Internal target tracker for logic checks
targetWire  DWORD ?

.code

;-----------------------------------------------------
; CountColors: Tallies color frequencies in wireColors
; Returns: AL = Red, AH = Blue, BL = Green, BH = Yellow
;-----------------------------------------------------
CountColors PROC USES ecx esi edx ; Saves and restores ecx, esi, edx on stack
    xor eax, eax ; AL = Red (0), AH = Blue (0)
    xor ebx, ebx ; BL = Green (0), BH = Yellow (0)
    movzx ecx, wireCount ; Zero-extend wireCount into ecx
    xor esi, esi
CountLp:
    mov dl, wireColors[esi]
    cmp dl, WIRE_RED
    je  IncRed
    cmp dl, WIRE_BLUE
    je  IncBlue
    cmp dl, WIRE_GREEN
    je  IncGreen
    inc bh ; Fallthrough: must be WIRE_YELLOW
    jmp NextWire
IncRed:   inc al
    jmp NextWire
IncBlue:  inc ah
    jmp NextWire
IncGreen: inc bl
NextWire:
    inc esi
    loop CountLp ; Repeat for all wires
    ret
CountColors ENDP

;-----------------------------------------------------
; GenBombAttributes: Random 16-bit code & colors 0-3
;-----------------------------------------------------
GenBombAttributes PROC
    mov eax, 10000h ; Range: 0 to 65535
    call RandomRange
    mov bombCode, ax

    mov ecx, MAX_WIRES
    xor esi, esi
GenColorLoop:
    mov eax, NUM_COLORS ; Range: 0 to 3
    call RandomRange
    mov wireColors[esi], al
    inc esi
    loop GenColorLoop ; Repeat for all wires
    ret
GenBombAttributes ENDP

;-----------------------------------------------------
; EvalRules: Evaluates colors and bombCode to set targetWire
;-----------------------------------------------------
EvalRules PROC USES eax ebx edx esi
    call CountColors ; AL=Red, AH=Blue, BL=Green, BH=Yellow
    cmp wireCount, 5
    je FiveWireRules
    cmp wireCount, 6
    je SixWireRules
    
    ; Rule 1: >1 red and bombCode is odd -> cut wire 1 (2nd wire)
    cmp al, 1
    jbe CheckRule2
    test bombCode, 1
    jz  CheckRule2
    mov targetWire, 1
    ret

CheckRule2: ; Rule 2: Last wire yellow and 0 blue -> cut wire 0 (1st wire)
    movzx esi, wireCount
    dec esi ; Convert wire count to the last 0-based index
    cmp wireColors[esi], WIRE_YELLOW
    jne CheckRule3
    cmp ah, 0
    jne CheckRule3
    mov targetWire, 0
    ret

CheckRule3: ; Rule 3: Exactly 1 green -> cut wire 2 (3rd wire)
    cmp bl, 1
    jne DefaultRule
    mov targetWire, 2
    ret

DefaultRule: ; Fallback: cut wire 3 (4th wire)
    mov targetWire, 3
    ret

FiveWireRules:
    cmp bh, 1
    jbe FiveCheckNoRed
    test bombCode, 1
    jz FiveCheckNoRed
    mov targetWire, 4
    ret

FiveCheckNoRed: cmp al, 0
    jne FiveCheckBlue
    mov targetWire, 1
    ret

FiveCheckBlue: cmp ah, 1
    jne FiveDefault
    mov targetWire, 3
    ret

FiveDefault: mov targetWire, 0
    ret

SixWireRules:
    cmp bh, 0
    jne SixCheckLast
    test bombCode, 1
    jnz SixCheckLast
    mov targetWire, 2
    ret
SixCheckLast:
    movzx esi, wireCount
    dec esi
    cmp wireColors[esi], WIRE_RED
    jne SixCheckBlue
    mov targetWire, 3
    ret
SixCheckBlue: cmp ah, 2
    jb SixDefault
    mov targetWire, 4
    ret
SixDefault: mov targetWire, 5
    ret
EvalRules ENDP

;-----------------------------------------------------
; InitBomb: Picks a wire count and resets strikes and wire arrays
;-----------------------------------------------------
InitBomb PROC USES eax ecx esi
    mov strikes, 0 ; Reset strikes to 0
    mov eax, MAX_WIRES - MIN_WIRES + 1
    call RandomRange
    add eax, MIN_WIRES
    mov wireCount, al

    ; Clear wireCut array (0 = uncut)
    mov ecx, MAX_WIRES
    xor esi, esi
ClearCutLoop:
    mov wireCut[esi], 0 ; Mark wire as uncut
    inc esi
    loop ClearCutLoop ; Repeat for all wires

    call GenBombAttributes ; Generate random bomb code and wire colors
    call EvalRules ; Determine which wire is safe based on the rules
    ret
InitBomb ENDP

;-----------------------------------------------------
; CutWire: wireNum:DWORD (0-based)
; Returns EAX: RESULT_OK, RESULT_STRIKE, RESULT_INVALID
;-----------------------------------------------------
CutWire PROC USES esi, wireNum:DWORD ; Saves and restores esi on stack and takes wireNum as input
    mov esi, wireNum
    movzx eax, wireCount
    cmp esi, eax
    jae InvalidCut ; Out of bounds
    cmp wireCut[esi], 1
    je  InvalidCut ; Already cut
    mov wireCut[esi], 1 ; Mark severed

    mov eax, targetWire
    cmp esi, eax ; Compare cut wire with target wire
    jne WrongWire ; Wrong wire cut
    mov eax, RESULT_OK ; Correct wire cut
    ret
WrongWire:
    inc strikes ; Increment strike count for wrong wire
    mov eax, RESULT_STRIKE
    ret
InvalidCut:
    mov eax, RESULT_INVALID
    ret
CutWire ENDP

;-----------------------------------------------------
; CheckCode: enteredCode:DWORD
; Returns EAX: RESULT_DEFUSED or RESULT_STRIKE
;-----------------------------------------------------
CheckCode PROC enteredCode:DWORD ; Takes the entered code as input and checks against the bomb code
    movzx eax, bombCode
    xor eax, 5A5Ah ; Disarm cipher key
    cmp enteredCode, eax
    jne WrongCode ; Entered code is incorrect
    mov eax, RESULT_DEFUSED ; Correct code entered
    ret
WrongCode:
    inc strikes ; Increment strike count for wrong code
    mov eax, RESULT_STRIKE
    ret
CheckCode ENDP

END