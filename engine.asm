; engine.asm - Bomb Defusal game: timer, HUD, input
; Yosef Alhedr - Henry Case
INCLUDE Irvine32.inc
INCLUDE bomb.inc

; We learned it from Microsoft's Win32 API docs: Beep(frequency in Hz, duration in ms).
Beep PROTO, dwFreq:DWORD, dwDuration:DWORD

CODE_ROW   = 11 ; "Bomb code: XXXX"
PROMPT_ROW = 12 ; "Press a wire number" / PIN prompt
MSG_ROW    = 13 ; "Wrong PIN!"
END_ROW    = 15 ; final message

.data
timeLeftMs DWORD TIME_LIMIT_MS ; ms left on the timer
startTick DWORD ? ; GetTickCount value when the game started
msgBomb BYTE "DEFUSE THE BOMB! YOU HAVE 2 MINUTES", 0
msgTimeUp BYTE "BOOM! Time is up.",0
msgTime BYTE "Time left: ",0
msgHint BYTE "Cut the correct wire, then enter the PIN. Rules: MANUAL.md", 0
msgCode BYTE "Bomb code: ",0
msgStrikes BYTE "Strikes: ",0
msgOutOf BYTE "/3",0
msgKeys BYTE "Press a wire number to cut it",0
msgBoom3 BYTE "BOOM! THREE STRIKES!!!",0
msgPin BYTE "Wire cut! Enter the PIN (hex): ",0
msgBlank BYTE "        ",0 ; erases an old PIN
msgWrongPin BYTE "Wrong PIN! Strike. Try again.",0
msgWin BYTE "BOMB DEFUSED! You win!",0
; Explosion frames
boom1 BYTE "                     ",0Dh,0Ah
      BYTE "                     ",0Dh,0Ah
      BYTE "         (*)         ",0Dh,0Ah
      BYTE "                     ",0Dh,0Ah
      BYTE "                     ",0
boom2 BYTE "                     ",0Dh,0Ah
      BYTE "       \  |  /       ",0Dh,0Ah
      BYTE "     -- (***) --     ",0Dh,0Ah
      BYTE "       /  |  \       ",0Dh,0Ah
      BYTE "                     ",0
boom3 BYTE "   *  .  \|/  .  *   ",0Dh,0Ah
      BYTE " .   \  (###)  /   . ",0Dh,0Ah
      BYTE "  -- B O O M ! ! --  ",0Dh,0Ah
      BYTE " '   /  (###)  \   ' ",0Dh,0Ah
      BYTE "   *  '  /|\  '  *   ",0
	  
framePtrs DWORD boom1, boom2, boom3 ; frames in the order they play
msgCut BYTE " (cut)",0 ; shown after a cut wire
msgNoCut BYTE "      ",0 ; same length, blank for uncut wires

; Wires:
msgWire BYTE "Wire ",0
msgColon BYTE ": ",0
nameRed BYTE "red",0
nameBlue BYTE "blue",0
nameGreen BYTE "green",0
nameYellow BYTE "yellow",0
namePtrs DWORD nameRed, nameBlue, nameGreen, nameYellow ; we put the same order as WIRE_RED..etc
wireAttr BYTE lightRed, lightBlue, lightGreen, yellow ; screen color to draw each wire color

.code
main PROC
	mov edx, OFFSET msgBomb 
	call WriteString ; Show the start message
	call Crlf
	mov edx, OFFSET msgHint
	call WriteString
	call Crlf
	call Randomize ; seed the random numbers once
	INVOKE InitBomb ; logic.asm: random wires and codes
	mov dh, CODE_ROW
	mov dl, 0 ; column 0
	call Gotoxy
	mov edx, OFFSET msgCode
	call WriteString ; "Bomb code: "
	movzx eax,  bombCode ; from logic.asm
	mov ebx, 2 ; 2 bytes = 4 hex digits
	call WriteHexB
	mov dh, PROMPT_ROW
	mov dl, 0 
	call Gotoxy
	mov edx, OFFSET msgKeys
	call WriteString
	INVOKE GetTickCount ; eax is ms since windows started
	mov startTick, eax
	
	
	GL: ; Game Loop
	INVOKE GetTickCount ; EAX = ms since Windows started
    sub  eax, startTick ; EAX = ms since the game started
    cmp  eax, TIME_LIMIT_MS ; has the time limit passed?
    jae  TimeUp ; yes: game over
    mov  ebx, TIME_LIMIT_MS
    sub  ebx, eax ; EBX = ms left
    mov  timeLeftMs, ebx ; save it
    
	mov dh, 2 ; Row 2
	mov dl, 0 ; Column 0
	call Gotoxy ; Moving the cursor there
	mov edx, OFFSET msgTime
	call WriteString ; "Time left: "
	mov eax, timeLeftMs
	mov edx, 0 ; Clear EDX before the division
	mov ecx, 1000
	div ecx ; Seconds left
	call WriteDec 
	mov al, ' ' 
	call WriteChar ; now instead of printing 990 after 100, it prints 99 after 100
	call DrawStrikes ; Strikes: n/3
	call DrawWires ; show the 4 wired under the timer
	call ReadKey ; check the keyboard without waiting
	jz NoKey 
	cmp al, '1'
	jb NoKey ; not a wire number
	sub al, '1' ; '1'-'6' --> 0-5
	cmp al, wireCount
	jae NoKey ; past the last wire of this game
	movzx eax, al
	INVOKE CutWire, eax
	cmp eax, RESULT_OK
	je PinStep ; correct wire: ask for the PIN
	cmp eax, RESULT_STRIKE
	jne NoKey ; not strike? nothing
	cmp strikes, MAX_STRIKES
	jae Exploded                
	call CorruptNames ; make the wire names harder to read

NoKey:
	INVOKE Sleep, TICK_MS ; wait 50 ms
    jmp  GL ; check again
	PinStep:
	call DrawWires ; redraw the wires
	call DrawStrikes
	mov dh, PROMPT_ROW
	mov dl, 0
	call Gotoxy
	mov edx, OFFSET msgPin
	call WriteString ; "Wire cut! Enter the PIN (hex): "
	mov edx, OFFSET msgBlank
	call WriteString ; erase the previous attempt
	mov dh, PROMPT_ROW
	mov dl, LENGTHOF msgPin - 1 ; column right after the prompt
	call Gotoxy
	call ReadHex ; EAX = PIN typed (timer pauses while typing)
	mov ebx, eax ; save the PIN
	INVOKE GetTickCount
	sub eax, startTick
	cmp eax, TIME_LIMIT_MS
	jae TimeUp ; took too long to type it
	INVOKE CheckCode, ebx ; logic.asm checks the PIN
	cmp eax, RESULT_DEFUSED
	je Defused
	cmp strikes, MAX_STRIKES
	jae Exploded ; 3rd strike
	call CorruptNames
	mov dh, MSG_ROW
	mov dl, 0
	call Gotoxy
	mov edx, OFFSET msgWrongPin
	call WriteString
	jmp PinStep ; ask again

Defused:
	INVOKE GetTickCount ; freeze the timer at the moment of defusing
	sub eax, startTick ; ms since the game started
	mov ebx, TIME_LIMIT_MS
	sub ebx, eax ; ms left
	mov eax, lightGreen
	call SetTextColor ; timer and win message in green
	mov dh, 2 ; timer row
	mov dl, 0
	call Gotoxy
	mov edx, OFFSET msgTime
	call WriteString ; "Time left: "
	mov eax, ebx
	mov edx, 0
	mov ecx, 1000
	div ecx ; seconds left
	call WriteDec
	call PlayWinSound ; victory tune
	mov edx, OFFSET msgWin
	jmp EndGame
	
	Exploded:
		call FlashScreen ; red flashes
		call PlayExplosion ; explosion frames
		call PlayBoomSound ; crackle + rumble
		call DrawStrikes ; show 3/3
		mov edx, OFFSET msgBoom3
		jmp EndGame
		
	TimeUp:
		mov edx, OFFSET msgTimeUp
		call FlashScreen ; red flashes
		call PlayExplosion ; explosion frames
		call PlayBoomSound ; crackle + rumble
	
	EndGame: 
		push edx ; keep the msg addrs
		mov dh, END_ROW
		mov dl, 0
		call Gotoxy
		pop edx 
		call TypeOut ; type the final message letter by letter
		call Crlf
		
    
		exit


main ENDP
DrawWires PROC USES eax ebx edx esi
	mov esi, 0
DrawL: ; Draw Loop 
	mov eax, esi
	add al, 4 ; row = 4 + wire
	mov dh, al
	mov dl , 0 ; column 0
	call Gotoxy
	mov eax, lightGray 
	call SetTextColor ; a color for wire x
	mov edx, OFFSET msgWire
	call WriteString ; "Wire "
	mov eax, esi
	inc eax ; so the player sees 1-4 wires
	call WriteDec
	mov edx, OFFSET msgColon
	call WriteString
	movzx ebx, wireColors[esi] ; The color id
	mov eax, lightGray ; after a strike: no color hint
	cmp strikes, 0
	ja NoColor
	movzx eax, wireAttr[ebx] ; no strikes yet: real color
NoColor:
	call SetTextColor
	mov edx, namePtrs [ebx*TYPE namePtrs] ; edx is the address of the color name
	call WriteString ; colors 
	mov eax, lightGray ; goes back to the normal color
	call SetTextColor
	mov edx, OFFSET msgCut ; assume the wire is cut
	cmp wireCut[esi], 1
	je ShowCut
	mov edx, OFFSET msgNoCut ; not cut: print blanks
ShowCut:
	call WriteString
	inc esi ; next wire 
	movzx eax, wireCount ; wires in this game (4-6)
	cmp esi, eax
	jb DrawL
	ret
DrawWires ENDP
DrawStrikes PROC USES eax edx
	mov dh, 3 ; row 3
	mov dl, 0
	call Gotoxy
	mov edx, OFFSET msgStrikes
	call WriteString
	movzx eax, strikes
	call WriteDec
	mov edx, OFFSET msgOutOf
	call WriteString
	ret
DrawStrikes ENDP

;-----------------------------------------------------
; CorruptNames: after strike n, replaces letter n of every color
;-----------------------------------------------------
CorruptNames PROC USES eax ecx esi
	movzx ecx, strikes ; letter position to damage (1 or 2)
	mov esi, 0
CNLoop:
	mov eax, namePtrs[esi*TYPE namePtrs] ; address of one name
	mov BYTE PTR [eax+ecx], '#' ; overwrite one letter
	inc esi
	cmp esi, NUM_COLORS
	jb CNLoop
	ret
CorruptNames ENDP	

; PlayWinSound: short rising tune (C5, E5, G5)
;-----------------------------------------------------
PlayWinSound PROC USES eax ecx edx
	INVOKE Beep, 523, 120 ; C5
	INVOKE Beep, 659, 120 ; E5
	INVOKE Beep, 784, 250 ; G5 (held longer)
	ret
PlayWinSound ENDP

; PlayBoomSound: crackle (15 quick random low beeps), then a rumble
;-----------------------------------------------------
PlayBoomSound PROC USES eax ecx edx
	mov ecx, 15 ; number of crackles
Crackle:
	push ecx ; Beep changes ECX
	mov eax, 300
	call RandomRange ; EAX = 0..299
	add eax, 80 ; 80..379 Hz: low and rough
	INVOKE Beep, eax, 30 ; 30 ms each
	pop ecx
	loop Crackle
	INVOKE Beep, 60, 400 ; final low rumble
	ret
PlayBoomSound ENDP

; FlashScreen: flashes the whole screen red/black 3 times
FlashScreen PROC USES eax ecx
	mov ecx, 3 ; number of flashes
FlashLoop:
	mov eax, white + (red * 16) ; white on red
	call SetTextColor
	call Clrscr ; Clrscr fills the screen with the background color
	mov eax, 120
	call Delay
	mov eax, lightGray + (black * 16) ; back to normal
	call SetTextColor
	call Clrscr
	mov eax, 120
	call Delay
	loop FlashLoop
	ret
FlashScreen ENDP

; PlayExplosion: draws the 3 explosion frames, 300 ms apart
PlayExplosion PROC USES eax edx esi
	mov eax, yellow + (red * 16) ; yellow on red, like fire
	call SetTextColor
	mov esi, 0 ; frame index
FrameLoop:
	mov dh, 4 ; draw each frame at row 4, column 0
	mov dl, 0
	call Gotoxy
	mov edx, framePtrs[esi*TYPE framePtrs] ; address of this frame
	call WriteString
	mov eax, 300
	call Delay ; show it for 300 ms
	inc esi
	cmp esi, LENGTHOF framePtrs
	jb FrameLoop
	ret
PlayExplosion ENDP

; TypeOut: prints the string at EDX one letter at a time (80 ms each)
TypeOut PROC USES eax esi
	mov esi, edx ; ESI walks through the string
TypeLoop:
	mov al, [esi] ; next character
	cmp al, 0
	je TypeDone ; reached the 0 at the end
	call WriteChar
	mov eax, 80
	call Delay
	inc esi
	jmp TypeLoop
TypeDone:
	ret
TypeOut ENDP
	
END main
