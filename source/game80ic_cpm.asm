	page 0
	cpu z80
;--------------------------------------------------------------------
;
; GAME80IC for CP/M 
;
; GAME80 was created by Yooichi Takaoka for TK-80BS 
; and published in the January 1979 issue of Monthly ASCII magazine.
; The source code doesn't seem to be public.
; The copyright for the GAME80 binary code belongs to Yoichi Takaoka.
;
; I got the original binary code from here.
; (This is Old68fun's blog.)
; https://flexonsbd.blogspot.com/search/label/GAME80
;
; The GAME80 compiler was created by Satoshi Nakajima was featured 
; in the September 1979 issue of Monthly ASCII magazine.
; The copyright for the GAME80 compiler source code belongs to 
; Satoshi Nakajima.

; I performed reverse engineering to reconstruct the source code for
; GAME80 and the GAME80 compiler, while simultaneously implementing 
; functional improvements and adding new features.
;
; Thanks to Old68fun, Yooichi Takaoka, and Satoshi Nakajima.
;
; Ver.01 : 2022.12/2 for EMUZ80 and SBCZ80
; Ver.02 : 2023.4.12 for CP/M-80 & COMPILER
; Ver.03 : 2023.5.6 the source file is merged
;          with EMUZ80, SBCZ80 and AKI-80
;          A same binary code is used for SuperMEZ80(all in one)
;          and AKI-80.
;          target CPU : only Z80
; Ver.04 : 2026.10.24
;            Added text program file loading functionality to
;            the CP/M version.
;            Added the ability to invoke BDOS CALL from GAME program.
;            Extracted only the source code for CP/M.
;
;--------------------------------------------------------------------

CR	EQU	0DH
LF	EQU	0AH
BS	EQU	08H
DEL	EQU	7FH
ESC	equ	1BH
SPACE	equ	20h	; ' '
STP	equ	21h	; '!'

;-------------- CP/M------------------------------------
BDOS_CALL	equ	5		; CP/M Function call address
BDOS_ADR	equ	BDOS_CALL + 1	; BDOS CALL ADDRESS
CCP_SIZE	equ	806h
GAME80_TOP	equ	100h
GAME_STACK	equ	PRG_START
G_STACK2	equ	GAME_STACK - 3ch

EOF_T	equ	1AH

CONS	EQU	1	;READ CONSOLE
TYPEF	EQU	2	;TYPE FUNCTION
DCIO	EQU	6	;Direct Console I/O

PRINTF	EQU	9	;BUFFER PRINT ENTRY
BRKF	EQU	11	;BREAK KEY FUNCTION (TRUE IF CHAR READY)
OPENF	EQU	15	;FILE OPEN
CLOSEF	EQU	16	;CLOSE FILE
DELF	EQU	19	;DELETE FUNCTION
READF	EQU	20	;READ FUNCTION
WRITEF	EQU	21	;WRITE FUNCTION
MAKEF	EQU	22	;MAKE FILE
SETDMA	EQU	26	;Set DMA address
GETLD	EQU	18h	;Get Logged Drives

FCB	EQU	5CH	;FILE CONTROL BLOCK ADDRESS
BUF	EQU	80H	;INPUT DISK BUFFER ADDRESS
;	FILE CONTROL BLOCK DEFINITIONS
FCBDN	EQU	FCB+0	;DISK NAME
FCBFN	EQU	FCB+1	;FILE NAME
FCBFT	EQU	FCB+9	;DISK FILE TYPE (3 CHARACTERS)
FCBRL	EQU	FCB+12	;FILE'S CURRENT REEL NUMBER
FCBRC	EQU	FCB+15	;FILE'S RECORD COUNT (0 TO 128)
FCBCR	EQU	FCB+32	;CURRENT (NEXT) RECORD NUMBER (0 TO 127)
FCBLN	EQU	FCB+33	;FCB LENGTH
;-------------------------------------------------------

KBUF_SIZE	equ	100

L3D_09H		equ	3D09H

	ORG	GAME80_TOP
	
CBOOT:	JP	GAME_START	; 00 :8600
WBOOT:	JP	G_READY		; 03 :8603
CONIN:	JP	GET_PUTCH	; 06 :8C96
CONOUT:	JP	PUTCH		; 09 :8C99
CONST:	JP	SENCE		; 0C :8C9C
	jp	STROUT		; 0F: 8785
;-------------- CP/M------------------------------------
BDCALL:	jr	in_bcall	; 12: >=$112
;
; BDOS CALL Register I/F

; offset 0 1 2 3 4 5 6 7 (BYTE)
;       +-+-+-+-+-+-+-+-
;  $114 |A|-|C|-|E|D|L|H|
;       +-+-+-+-+-+-+-+-
; offset 0   1   2   3   (WORD)
;
; ex)
; Z=$114
; Z:2)=yy     : C  <- yy   (BDOS CALL No.$11)
; Z(2)=pppp   : DE <- pppp (BDOS INPUT ADDRESS)
; >=$112      : BDOS CALL
; r= Z:0)     : r <- A  (return value)
; l=Z(3)      : l <- HL (return address)
;                                      offset|byte|word| ;
;				;-----+------+----+----+
areg	ds	1		; A	$114 | 0  | 0  |
	ds	1		; blank	$115 | 1  |    |
creg	ds	1		; C	$116 | 2  | 1  |
breg	ds	1		; B	$117 | 3  |    |
ereg	ds	1		; E	$118 | 4  | 2  |
dreg	ds	1		; D	$119 | 5  |    |
lreg	ds	1		; L	$11A | 6  | 3  |
hreg	ds	1		; H	$11B | 7  |    |
c_prog	ds	2		;       $11C | copy '='|
;				;       $11D |         |
;
; BDOS CALL I/F for GAME program
;
in_bcall:
	push	af
	push	hl
	push	bc
	push	de
	
	ld	a, (areg)	; A
	ld	bc, (creg)	; bc
	ld	de, (ereg)	; de
	call	BDOS_CALL
	ld	(areg), a	; 
	ld	(lreg), hl	; hl

	pop	de
	pop	bc
	pop	hl
	pop	af
	ret

; System variable
; * : (V_8D58H) ; End address of program memory (variable)
; = : (V_8D7EH) ; program start address (variable)
; & : (V_8D50H) ; program end address (variable)
; \ : (V_3CH)   ; Top address of the program area (permanent)
; ] : (V_3EH)   ; End address of program memory (permanent)
; [ : (V_3AH)   ; Compiler start address (permanent)
; ` : (V_44H)   ; Start address of compiled program (variable)

GAME_START:
	LD	HL, GAME_WORK
	ld	c, work_end - GAME_WORK
clr_lp:
	xor	a
	ld	(hl),a
	inc	hl
	dec	c
	jr	nz, clr_lp

;-------------- GAME80IC -------------------------------
	ld	hl, GAME80C_TOP	; set start address of compiler
	ld	(V_3AH), hl	; save compiler address to '['
	ld	hl, Z0007	; main loop entry point
	ld	(V_44H), hl	; save init start address of compiled program
;-------------------------------------------------------
	LD	HL,PRG_START	;8606
	LD	(V_3CH),HL
;-------------- CP/M------------------------------------
	ld	(rw_sw), a	; init file read/write switch
	ld	(st_adr), hl	; save load address
;-------------------------------------------------------
	LD	(V_8D7EH),HL	;8609
	LD	(V_8D50H),HL	;860C
	LD	(HL),0FFH	;860F [&=0 : clear program]

	; init SP & 
	LD	SP,GAME_STACK	;8617
	LD	HL,G_STACK2	;861A
	LD	(V_8D88H),HL	;861D

	ld	hl, opnmsg
	call	STROUT		; OUT opening masseage

;-------------- CP/M------------------------------------
	LD	HL,(BDOS_ADR)	;get BDOS CALL ADDR
	ld	de, CCP_SIZE
	scf
	ld	a, l
	sbc	a, e
	ld	l, a
	ld	a, h
	sbc	a, d
	ld	h, a		; get TPA end address (CCP-1): -1(carry)
				; ccp top address = HL - DE
	LD	(V_8D58H),HL	; save to '*'
	ld	(V_3EH), hl	; save to ']' : default end address of program memory
;
; read program
;
;Command Line Syntax
; GAME80IC [filename [[/B | /P]address(Hex)]]<CR>
;
;(Ex)
; A>GAME80IC filename<cr>		; read text file to program area(=)
; A>GAME80IC filename /P$4000<cr>	; read text file to memory 4000H
;                            		; system variable(=) is updated to 4000h.
;                            		; system variable(&) is update to program end
; A>GAME80IC filename /B$8000<cr>	; read binary file to memory 8000H
;                            		; system valiables are not changed
	ld	hl, BUF
	ld	a, (hl)
	or	a
	jr	z, G_READY	; Nothing read request
	
	; check option /B or /P
	inc	hl
	ex	de, hl
	ld	c, a
	xor	a
	ld	b, a
	add	hl, bc
	ld	(hl), a		; set NULL for string end
	ex	de, hl

	ld	a, 1
	ld	(rw_sw), a	; set reading mode
	call	chk_op		; check option sw. /B or /P
	call	open_file
	
	ld	a, (op_sw)
	or	a
	jr	z, skp_msg	; 
	jp	load_bin
;-------------------------------------------------------

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
; GAME80IC main loop
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

G_READY:
Z0007:
;-------------- CP/M------------------------------------
	xor	a
	ld	(op_sw), a	; set default. (load file is text)
	ld	(rw_sw), a	; clear r/w switch(no file accsess mode)
	ld	hl, (V_8D7EH)
	ld	(c_prog), hl	; copy current program start address
;-------------------------------------------------------

	LD	HL,RDY_M	;8620
	CALL	STROUT		;8623
skp_msg:
	LD	SP,GAME_STACK	;8617
	LD	HL,G_STACK2	;861A
	LD	(V_8D88H),HL	;861D

;-------------- GAME80IC -------------------------------
; sence_msk, in_key
; ver_no "04"
; V_06H : address of "A" valiable
; V_30H	: address of "V" valiable
; V_38H	: address of "Z" valiable

	ld	hl, V_06H
	ld	(V_06H), hl	; save top address of valiables to "A"
	ld	hl, (ver_no)
	ld	(V_30H), hl	; save Version to valiable "V"
	ld	hl, sence_msk
	ld	(V_38H), hl	; save Sence key SW to valiable "Z"
	xor	a
	ld	(hl), a		; clear mask sence key
	ld	(in_key),a	; clear tmp key buffer
;-------------------------------------------------------
	
Z0033:	CALL	Z0004		;8626 input string
	jp	NC,Z0005	;8629

	LD	(V_8D42H),HL	;862C
	CALL	Z0006		;862F
	jr	Z,Z0007_1	;8632

Z0015:	CALL	Z0008		;8635
Z0011:	jp	M,Z0007_1	;8638

	LD	(V_8D42H),HL	;863B
Z0016:	INC	HL		;863E
	INC	HL		;863F
	LD	A,(HL)		;8640
	CP	SPACE		;8641
	jr	NZ,Z0009	;8643
	CALL	C_08807H	;8646
	jr	NZ,Z0010	;8649
	INC	HL		;864C
	LD	A,(HL)		;864D
	AND	A		;864E
	jr	Z0011		;864F

Z0007_1:
	call	CRLF
	jp	Z0007

Z0009:	CALL	Z0012		;8655
	jr	Z0011		;8658

Z0010:	LD	HL,(V_8D42H)	;865B
	LD	(V_8D72H),HL	;865E
	CALL	Z0013		;8661
	JP	M,Z0007_1	;8664

;	LD	C,072H		;8667
	LD	C,V_8D72H & 0ffh	;8667
	CALL	Z0014		;8669
	jr	Z,Z0015		;866C
	jr	Z0016		;866F

Z0005:	LD	(V_8D74H),HL	;8672
	EX	DE,HL		;8675
	LD	(V_8D4AH),HL	;8676
	EX	DE,HL		;8679
	LD	A,(HL)		;867A

	CP	02FH		;867B
;	CP	'0'-1		;867B

	jr	NZ,Z0017	;867D

Z0025:	CALL	Z0008		;8680
;
; 0: print list
;

Z0020:	CALL	CRLF
prg_lst:
	LD	A,(HL)		; get a character
	AND	A		; check program end (0ffh)
	JP	M,Z0007		; jump, if program end

	CALL	Z0019		; print list 1 line
	jr	Z0020

Z0019:	LD	(V_8D42H),HL	; save pointer
	LD	D,(HL)
	INC	HL
	LD	E,(HL)		; get line No.(HEX) to DE
	PUSH	HL
	LD	C,05H		; set counter to 5 decimal digits
	CALL	prt_lno		; print line No. with Right-aligned 5 digits
	POP	HL		;
	INC	HL		;
	jp	STROUT		; print program text

Z0023:	LD	HL,(V_8D42H)	;86A5
	INC	HL		;86A8
Z0022:	INC	HL		;86A9
	LD	A,(HL)		;86AA
	OR	A		;86AB
	jr	NZ,Z0022	;86AC

	INC	HL		;86AF
	RET			;86B0

Z0008:	LD	HL,(V_8D7EH)	;86B1	hl : top of program area
Z0024:	LD	(V_8D42H),HL	;86B4	clear program counter?
Z0013:	LD	A,(HL)		;86B7
	AND	A		;86B8
	RET	M		;86B9

	EX	DE,HL		;86BA
	LD	HL,(V_8D4AH)	;86BB
	EX	DE,HL		;86BE
	INC	HL		;86BF
	LD	A,(HL)		;86C0
	SUB	E		;86C1
	DEC	HL		;86C2
	LD	A,(HL)		;86C3
	SBC	A,D		;86C4
	RET	NC		;86C5

Z0012:	CALL	Z0023		;86C6
	jr	Z0024		;86C9

Z0017:	LD	HL,(V_8D4AH)	;86D4
	LD	A,D		;86D7
	AND	A		;86D8
	JP	M,Z0007_1	;86D9

	OR	E		;86DC
	jr	Z,Z0025		;86DD

	LD	HL,(V_8D50H)	;86E0
	LD	A,(HL)		;86E3
	INC	A		;86E4
	jp	NZ,Z0007_1	;86E5

	CALL	Z0008		;86E8
	JP	M,Z0026		;86EB

	LD	B,(HL)		;86EE
	INC	HL		;86EF
	LD	L,(HL)		;86F0
	LD	H,B		;86F1
;	LD	C,04AH		;86F2
	LD	C,V_8D4AH & 0ffh	;86F2
	CALL	Z0014		;86F4
	jr	NZ,Z0026	;86F7

	CALL	Z0023		;86FA
	EX	DE,HL		;86FD
	LD	HL,(V_8D42H)	;86FE
	EX	DE,HL		;8701

;Z0027:	LD	C,050H		;8702
Z0027:	LD	C,V_8D50H & 0ffh	;8702
	CALL	Z0014		;8704
	LD	A,(HL)		;8707
	LD	(DE),A		;8708
	INC	HL		;8709
	INC	DE		;870A
	jr	NZ,Z0027	;870B

	EX	DE,HL		;870E
	DEC	HL		;870F
	LD	(V_8D50H),HL	;8710
Z0026:	LD	HL,(V_8D74H)	;8713
	LD	E,03H		;8716
	LD	A,(HL)		;8718
	OR	A		;8719
	jr	Z,Z0028		;871A

Z0029:	INC	E		;871D
	INC	HL		;871E
	LD	A,(HL)		;871F
	OR	A		;8720
	jr	NZ,Z0029	;8721

	LD	D,A		;8724
	LD	HL,(V_8D50H)	;8725
	ADD	HL,DE		;8728
	PUSH	HL		;8729
	EX	DE,HL		;872A
	LD	HL,(V_8D58H)	;872B
	CALL	C_8A03		;872E
	jp	NC,Z0007_1	;8731

	LD	HL,(V_8D50H)	;8734
	EX	DE,HL		;8737
	POP	HL		;8738
	LD	(V_8D50H),HL	;8739
	EX	DE,HL		;873C
	INC	HL		;873D

Z0031:	DEC	HL		;873E
	LD	A,(HL)		;873F
	LD	(DE),A		;8740
	DEC	DE		;8741
;	LD	C,042H		;8742
	LD	C,V_8D42H & 0FFh	;8742
	CALL	Z0014		;8744
	jr	NZ,Z0031	;8747

	EX	DE,HL		;874A
	LD	HL,(V_8D4AH)	;874B
	EX	DE,HL		;874E
	LD	(HL),D		;874F
	INC	HL		;8750
	LD	(HL),E		;8751
	EX	DE,HL		;8752
	LD	HL,(V_8D74H)	;8753

Z0032:	LD	A,(HL)		;8756
	INC	HL		;8757
	INC	DE		;8758
	LD	(DE),A		;8759
	OR	A		;875A
	jr	NZ,Z0032	;875B

Z0028:	LD	SP,GAME_STACK	;875E
	jp	Z0033		;8761

;Z0014:	LD	B,08DH		;8764
Z0014:	LD	B,GAME_WORK >> 8	;8764

	LD	A,(BC)		;8766
	CP	L		;8767
	RET	NZ		;8768

	INC	BC		;8769
	LD	A,(BC)		;876A
	CP	H		;876B
	RET			;876C

Z0138:	LD	HL,V_8D87H	;876D
	LD	(HL),00H	;8770
Z0035:	PUSH	HL		;8772
	LD	HL,0AH		;8773
	CALL	Z0034		;8776
	LD	A,L		;8779

	ADD	A,030H		;877A
;	ADD	A,'0'		;877A

	POP	HL		;877C
	DEC	HL		;877D
	LD	(HL),A		;877E
	LD	A,E		;877F
	OR	D		;8780
	jr	NZ,Z0035	;8781
	RET			;8784

; put string, 
STROUT:
	XOR	A		;8785

Z0047:	LD	B,A		;8786
Z0038:	LD	A,(HL)		;8787
	INC	HL		;8788
	CP	B		;8789
	jr	Z,Z0036		;878A

	CALL	PUTCH		;878D
	jr	Z0038		;8790

Z0036:	;check mask sence
	ld	a, (sence_msk)
	or	a
	ret	nz

	CALL	CONST		;8793
	RET	NC		;8796

	CALL	GETCH		;8797
	CP	ESC		;879A
	jp	Z,Z0007_1	;879C

	CP	SPACE		;879F
	RET	NZ		;87A1
	jp	GETCH		;87A2

Z0051:	CP	SPACE		;87A5
	jr	Z,C_08807H	;87A7
	LD	D,A		;87AA
	SUB	A		;87AB
	LD	(V_8D4AH),A	;87AC
	LD	(V_8D4AH+1),A	;87AF
	INC	HL		;87B2
	LD	A,(HL)		;87B3
	DEC	HL		;87B4
	LD	E,A		;87B5
	AND	0DFH		;87B6
	LD	A,D		;87B8
	jr	NZ,Z0041	;87B9

	CP	05DH		;87BC
	jr	NZ,Z0042	;87BE

	CALL	Z0043		;87C1
	jr	Z0044		;87C4

Z0042:	CP	040H		;87C7
;Z0042:	CP	'@'		;87C7

	jr	NZ,Z0041	;87C9

	INC	HL		;87CC
	LD	(V_8D46H),HL	;87CD
	SUB	A		;87D0
	LD	DE,00H		;87D1
	CALL	Z0045		;87D4
	jr	Z0044		;87D7

Z0041:	CP	022H		;87DA
;Z0041:	CP	'"'		;87DA

	jr	NZ,Z0046	;87DC
	INC	HL		;87DF
	CALL	Z0047		;87E0
	jr	Z0006		;87E3

Z0046:	CP	02FH		;87E6
;Z0046:	CP	'/'		;87E6

	jr	NZ,Z0048	;87E8

	CALL	CRLF		;87EB

C_08807H:
	inc	hl
	jr	Z0006

Z0048:	LD	(V_8D72H),HL	;87F1
	CALL	Z0049		;87F4
	CALL	Z0050		;87F7
	CALL	Z0036		;87FA
	LD	HL,(V_8D4AH)	;87FD
	LD	A,H		;8800
	OR	L		;8801
	RET	NZ		;8802

Z0044:	LD	HL,(V_8D46H)	;8803
Z0006:	LD	A,(HL)		;8808
	AND	A		;8809
	jr	NZ,Z0051	;880A
	RET			;880D

Z0045:	EX	DE,HL		;880E
	LD	(V_8D6AH),HL	;880F
	EX	DE,HL		;8812
	CALL	Z0052		;8813
	LD	HL,V_8D6AH	;8816
	jp	Z0053		;8819

Z0060:	PUSH	DE		;881C
	INC	HL		;881D
	CALL	Z0054		;881E
	CALL	Z0045		;8821
	POP	DE		;8824
	RET			;8825

Z0056:	LD	A,03DH		;8826
;Z0056:	LD	A,'='		;8826
	jp	Z0055		;8828

Z0049:	LD	A,(HL)		;882B
	INC	HL		;882C
	AND	0DFH		;882D
	jr	Z,Z0056		;882F

	CP	01DH		;8832
	jr	NZ,Z0049	;8834

Z0054:	CALL	Z0057		;8837
Z0062:	LD	A,(HL)		;883A
	AND	0DFH		;883B
	jr	Z,Z0058		;883D

	CP	09H		;8840
	jr	Z,Z0059		;8842

	CP	0CH		;8845
	jr	Z,Z0060		;8847

	CALL	Z0061		;884A
	LD	HL,(V_8D5AH)	;884D
	jr	Z0062		;8850

Z0058:	LD	(V_8D46H),HL	;8853
	RET			;8856

Z0059:	INC	HL		;8857
	RET			;8858

Z0057:	CALL	Z0063		;8859
	RET	NC		;885C

	CP	02DH		;885D
;	CP	'-'		;885D
	jr	NZ,Z0064	;885F

	INC	HL		;8862
	CALL	Z0057		;8863
	jp	C_8A5B		;8866

Z0064:	CP	02BH		;8869
;Z0064:	CP	'+'		;8869
	jr	NZ,Z0066	;886B

	INC	HL		;886E
	CALL	Z0057		;886F
C_8872:
	LD	A,D		;8872
	AND	A		;8873
	jp	M,C_8A5B		;8874
	RET			;8877

Z0066:	CP	023H		;8878
;Z0066:	CP	'#'		;8878
	jr	NZ,Z0067	;887A

	INC	HL		;887D
	CALL	Z0057		;887E
C_8881:
	LD	A,D		;8881
	AND	A		;8882
	jp	Z0068		;8883

Z0067:	CP	025H		;8886
;Z0067:	CP	'%'		;8886
	jr	NZ,Z0069	;8888

	INC	HL		;888B
	CALL	Z0057		;888C
	EX	DE,HL		;888F
	LD	HL,(V_8D4EH)	;8890
	EX	DE,HL		;8893
	RET			;8894

Z0069:	CP	027H		;8895
;Z0069:	CP	"'"		;8895
	jr	NZ,Z0070	;8897

	INC	HL		;889A
	CALL	Z0057		;889B
C_889E:
	PUSH	HL		;889E
	PUSH	DE		;889F
	LD	HL,(V_8D52H)	;88A0

	LD	DE,L3D_09H	;88A3

	CALL	C_8A0F		;88A6
	INC	DE		;88A9
	EX	DE,HL		;88AA
	LD	(V_8D52H),HL	;88AB
	EX	DE,HL		;88AE
	POP	HL		;88AF
	LD	E,D		;88B0
	LD	D,00H		;88B1
	CALL	C_8A0F		;88B3
	LD	E,D		;88B6
	LD	D,00H		;88B7
	POP	HL		;88B9
	INC	DE		;88BA
	RET			;88BB

Z0070:	CP	022H		;88BC
;Z0070:	CP	'"'		;88BC
	jr	NZ,Z0072	;88BE

	LD	D,00H		;88C1
	INC	HL		;88C3
	LD	E,(HL)		;88C4
	INC	HL		;88C5
	INC	HL		;88C6
	RET			;88C7

Z0072:	CP	024H		;88C8
;Z0072:	CP	'$'		;88C8
	jr	NZ,Z0073	;88CA

	LD	D,00H		;88CD
	CALL	Z0074		;88CF
	jr	C,Z0075		;88D2

	CALL	CONIN		;88D5
	LD	E,A		;88D8
	RET			;88D9

Z0074:	INC	HL		;88DA
	LD	A,(HL)		;88DB
	SUB	030H		;88DC
;	SUB	'0'		;88DC
	jr	C,Z0076		;88DE

	CP	0AH		;88E1
	RET	C		;88E3

	SUB	07H		;88E4
	CP	0AH		;88E6
	jr	C,Z0076		;88E8

	CP	010H		;88EB
	RET			;88ED

Z0076:	CCF			;88EE
	RET			;88EF

Z0075:	LD	E,A		;88F0
	CALL	Z0074		;88F1
	RET	NC		;88F4

	EX	DE,HL		;88F5
	ADD	HL,HL		;88F6
	ADD	HL,HL		;88F7
	ADD	HL,HL		;88F8
	ADD	HL,HL		;88F9
	EX	DE,HL		;88FA
	ADD	A,E		;88FB
	jr	Z0075		;88FC

Z0073:	CP	03FH		;88FF
;Z0073:	CP	'?'		;88FF
	jr	NZ,Z0077	;8901

C_8904:
	PUSH	HL		;8904
	CALL	num_in		;8905
	CALL	Z0054		;8908
	POP	HL		;890B
	INC	HL		;890C
	RET			;890D

Z0077:	CP	028H		;890E
;Z0077:	CP	'('		;890E
	jr	NZ,Z0079	;8910

	INC	HL		;8913
	jp	Z0054		;8914

Z0079:	CALL	Z0080		;8917
	CP	03AH		;891A
;	CP	':'		;891A
	jr	Z,Z0081		;891C

	CALL	Z0082		;891F
	LD	E,(HL)		;8922
	INC	HL		;8923
	LD	D,(HL)		;8924
	jr	Z0083		;8925

Z0081:	CALL	Z0084		;8928
	LD	D,00H		;892B
	LD	E,(HL)		;892D
Z0083:	LD	HL,(V_8D70H)	;892E
	RET			;8931

Z0084:	CALL	Z0085		;8932
Z0088:	LD	A,(V_8D76H)	;8935
	ADD	A,E		;8938
	LD	E,A		;8939
	LD	A,(V_8D76H+1)	;893A
	ADC	A,D		;893D
	LD	D,A		;893E
	jr	Z0086		;893F

Z0082:	CP	028H		;8942
;Z0082:	CP	'('		;8942
	jr	NZ,Z0087	;8944

	CALL	Z0085		;8947
	EX	DE,HL		;894A
	ADD	HL,HL		;894B
	EX	DE,HL		;894C
	jr	Z0088		;894D

Z0085:	CALL	Z0087		;8950
	LD	C,(HL)		;8953
	INC	HL		;8954
	LD	H,(HL)		;8955
	LD	L,C		;8956
	LD	(V_8D76H),HL	;8957
	LD	HL,(V_8D70H)	;895A
	INC	HL		;895D
	jp	Z0054		;895E

Z0080:	LD	E,(HL)		;8961
Z0089:	INC	HL		;8962
	LD	A,(HL)		;8963
	CP	041H		;8964
;	CP	'A'		;8964
	LD	D,A		;8966
	JP	P,Z0089		;8967

	RET			;896A

;Z0087:	LD	D,08DH		;896B
Z0087:	LD	D,GAME_WORK >> 8	;896B
	LD	A,E		;896D
	AND	03FH		;896E
	ADD	A,02H		;8970
	ADD	A,A		;8972
	LD	E,A		;8973
Z0086:	LD	(V_8D70H),HL	;8974
Z0126:	EX	DE,HL		;8977
	LD	A,H		;8978
	OR	L		;8979
	RET			;897A

Z0061:	PUSH	DE		;897B
	LD	D,(HL)		;897C
	INC	HL		;897D
	LD	E,(HL)		;897E

	PUSH	DE		;897F
	LD	A,E		;8980
	SUB	03DH		;8981
;	SUB	'='		;8981
	jr	Z,Z0090		;8983

	DEC	A		;8986
	jr	NZ,Z0091	;8987

Z0090:	INC	HL		;898A
Z0091:	CALL	Z0057		;898B
	LD	(V_8D5AH),HL	;898E
	EX	DE,HL		;8991
	POP	DE		;8992

	LD	A,D		;8993
	CP	03DH		;8994
;	CP	'='		;8994
	jr	NZ,Z0092	;8996

	POP	DE		;8999
Z0097:	CALL	C_8A03		;899A
Z0068:	jr	NZ,Z0093	;899D

	LD	A,E		;89A0
	OR	A		;89A1
	jr	NZ,Z0093	;89A2

Z0100:	LD	DE,01H		;89A5
	OR	0FFH		;89A8
	RET			;89AA

Z0092:	CP	03CH		;89AB
;Z0092:	CP	'<'		;89AB
	jr	NZ,Z0094	;89AD

	LD	A,E		;89B0
	CP	03DH		;89B1
;	CP	'='		;89B1
	POP	DE		;89B3
	jr	Z,Z0095		;89B4

	CP	03EH		;89B7
;	CP	'>'		;89B7
	jr	NZ,Z0096	;89B9

	CALL	Z0097		;89BC
	jr	Z0098		;89BF

Z0095:	CALL	Z0099		;89C2
	jr	Z0098		;89C5

Z0096:	CALL	C_8A03		;89C8
	JP	M,Z0100		;89CB

Z0093:	LD	DE,00H		;89CE
	AND	00H		;89D1
	RET			;89D3

Z0094:	CP	03EH		;89D4
;Z0094:	CP	'>'		;89D4
	jr	NZ,Z0101	;89D6

	LD	A,E		;89D9
	CP	03DH		;89DA
;	CP	'='		;89DA
	POP	DE		;89DC
	jr	NZ,Z0099	;89DD

	CALL	Z0096		;89E0
	jr	Z0098		;89E3

Z0099:	CALL	C_8A03		;89E6
	jp	M,Z0093		;89E9

	CALL	Z0068		;89EC
Z0098:	LD	A,E		;89EF
	XOR	01H		;89F0
	LD	E,A		;89F2
	RET			;89F3

Z0101:	POP	DE		;89F4
	CP	02BH		;89F5
;	CP	'+'		;89F5
	jr	NZ,Z0102	;89F7
	EX	DE,HL		;89FA
	ADD	HL,DE		;89FB
	EX	DE,HL		;89FC
	RET			;89FD

Z0102:	CP	02DH		;89FE
;Z0102:	CP	'-'		;89FE
	jr	NZ,Z0103	;8A00

C_8A03:	LD	A,E		;8A03
	SUB	L		;8A04
	LD	E,A		;8A05
	LD	A,D		;8A06
	SBC	A,H		;8A07
	LD	D,A		;8A08
	RET			;8A09

Z0103:	CP	02AH		;8A0A
;Z0103:	CP	'*'		;8A0A
	jr	NZ,Z0104	;8A0C

C_8A0F:	PUSH	DE		;8A0F
	LD	C,010H		;8A10
	LD	DE,00H		;8A12
Z0107:	EX	(SP),HL		;8A15
	CALL	Z0105		;8A16
	EX	(SP),HL		;8A19
	jr	NC,Z0106	;8A1A

	EX	DE,HL		;8A1D
	ADD	HL,DE		;8A1E
	EX	DE,HL		;8A1F
Z0106:	ADD	HL,HL		;8A20
	DEC	C		;8A21
	jr	NZ,Z0107	;8A22

	POP	BC		;8A25
	RET			;8A26

Z0104:	CP	02FH		;8A27
;Z0104:	CP	'/'		;8A27
	jp	NZ,Z0055	;8A29

C_8A2C:
	LD	B,00H		;8A2C
	LD	A,H		;8A2E
	OR	A		;8A2F
	jr	NZ,Z0108	;8A30

	OR	L		;8A33
	jr	NZ,Z0109	;8A34

	LD	A,02FH		;8A37
;	LD	A,'/'		;8A37
	jp	Z0055		;8A39

Z0108:	JP	P,Z0109		;8A3C

	INC	B		;8A3F
	EX	DE,HL		;8A40
	CALL	C_8A5B		;8A41
	EX	DE,HL		;8A44

Z0109:	LD	A,D		;8A45
	OR	A		;8A46
	JP	P,Z0110		;8A47

	DEC	B		;8A4A
	CALL	C_8A5B		;8A4B

Z0110:	CALL	Z0034		;8A4E
	LD	(V_8D4EH),HL	;8A51
	LD	HL,(V_8D68H)	;8A54 
	LD	A,00H		;8A57
	CP	B		;8A59
	RET	Z		;8A5A

C_8A5B:	; DE = not(DE)+1 : negate DE
	LD	A,D		;8A5B
	CPL			;8A5C
	LD	D,A		;8A5D
	LD	A,E		;8A5E
	CPL			;8A5F
	LD	E,A		;8A60
	INC	DE		;8A61
	RET			;8A62

Z0034:	LD	C,00H		;8A63
Z0111:	INC	C		;8A65
	ADD	HL,HL		;8A66
	jr	NC,Z0111	;8A67

	CALL	Z0112		;8A6A
	PUSH	HL		;8A6D
	LD	HL,00H		;8A6E
	EX	(SP),HL		;8A71
Z0115:	CALL	C_8A03		;8A72
	CCF			;8A75
	jr	C,Z0113		;8A76

	EX	DE,HL		;8A79
	ADD	HL,DE		;8A7A
	EX	DE,HL		;8A7B
	OR	A		;8A7C
Z0113:	EX	(SP),HL		;8A7D
	LD	A,L		;8A7E
	RLA			;8A7F
	LD	L,A		;8A80
	LD	A,H		;8A81
	RLA			;8A82
	LD	H,A		;8A83
	EX	(SP),HL		;8A84
	DEC	C		;8A85
	jr	Z,Z0114		;8A86

	CALL	Z0105		;8A89
	jr	Z0115		;8A8C

Z0114:	POP	HL		;8A8F
	EX	DE,HL		;8A90
	RET			;8A91

Z0105:	OR	A		;8A92
Z0112:	LD	A,H		;8A93
	RRA			;8A94
	LD	H,A		;8A95
	LD	A,L		;8A96
	RRA			;8A97
	LD	L,A		;8A98
	RET			;8A99

Z0117:	LD	A,(HL)		;8A9A
	CP	03AH		;8A9B : cp ';'
	SCF			;8A9D
	RET	P		;8A9E

	CP	'0'		;8A9F
	SCF			;8AA1
	RET	M		;8AA2

	CCF			;8AA3
	RET			;8AA4

Z0004:	CALL	STRIN		;8AA5

;-------------- CP/M------------------------------------
	; check load request
	; hl ; string buffer address
	ld	a, (rw_sw)
	or	a
	jp	nz, Z0063
skip_1:
	ld	a, (hl)
	inc	hl
	cp	' '
	jr	z, skip_1

; read file
; <<filename [[/B | /P]address(Hex)]]<CR>
;(Ex)
; <<filename<cr>	 ; read text file to program area(=)
; <<filename /P$4000<cr> ; read text file to memory 4000H
;                        ; system variable(=) is updated to 4000h.
;                        ; system variable(&) is update to program end
; <<filename /B$8000<cr> ; load binary file to memory 8000H
;                        ; system valiables are not changed
; write data
; >>filename [/Baddress,end_address]<CR>
;(Ex)
; >>filename<cr>		; write program from program area(=)
; >>filename /$B8000,$824B<cr> 	; write binary file from memory 8000H

	; check read request
	cp	'<'
	jp	nz, pass_1
	ld	a, (hl)
	inc	hl
	cp	'<'
	jr	nz, pass_1
		
	; read data
	; check option /B or /P
	ld	a, 1
	ld	(rw_sw), a	; set reading mode
	push	hl

;	ld	c, 14		;string length "12345678.ABC /" = 14

	call	chk_op
	pop	hl

	call	make_fcb
	call	open_file

	ld	a, (op_sw)
	or	a
	jr	z, Z0004
load_bin:
	call	read_bin	; load binary file
	dec	hl
	ld	(ed_adr), hl

	LD	HL, STR_7
	CALL	STROUT
	LD	DE, (st_adr)
	PUSH	DE
	LD	B, D
	CALL	C_8C32
	POP	DE
	CALL	C_8C31
	LD	HL,STR_8
	CALL	STROUT
	LD	DE, (ed_adr)
	PUSH	DE
	LD	B,D
	CALL	C_8C32
	POP	DE
	CALL	C_8C31
	LD	HL, STR_9
	CALL	STROUT
	CALL	CRLF

	jp	G_READY

	; check write request
pass_1:
	cp	'>'
	jp	nz, pass_2
	ld	a, (hl)
	inc	hl
	cp	'>'
	jr	nz, pass_2

	; write data
	; check option /B or /P

	ld	(rw_sw), a	; set '>' : writing mode
	push	hl

;	ld	c, 14		;string length "12345678.ABC /" = 14

	call	chk_op
	pop	hl

	call	make_fcb
	call	open_file
	jp	write_data

;-------------------------------------------------------
pass_2:
	LD	HL,line_buf	;V_8D8A : srting buffer
	; get line number from string buffer
Z0063:	CALL	Z0117		;8AA8
	RET	C		;8AAB	return if char is not number

	EX	DE,HL		;8AAC de = point first char
	LD	HL,00H		;8AAD HL=0 (initial value)
Z0118:	LD	A,(DE)		;8AB0 A = '0' ~ '9'
	SUB	'0'		;8AB1 get 0 - 9

	LD	C,A		;8AB3
	LD	B,00H		;8AB4
	ADD	HL,BC		;8AB6 HL = HL+BC
	LD	B,H		;8AB7 BC = HL
	LD	C,L		;8AB8
	INC	DE		;8AB9 de : point next char
	EX	DE,HL		;8ABA
	CALL	Z0117		;8ABB
	CCF			;8ABE
	RET	NC		;8ABF

	EX	DE,HL		;8AC0
	ADD	HL,HL		;8AC1
	ADD	HL,HL		;8AC2
	ADD	HL,BC		;8AC3
	ADD	HL,HL		;8AC4 HL = HL * 10
	jr	Z0118		;8AC5

Z0050:	LD	HL,(V_8D72H)	;8AC8
	PUSH	DE		;8ACB
	LD	A,(HL)		;8ACC

	CP	040H		;8ACD
;	CP	'@'		;8ACD
	jr	NZ,Z0119	;8ACF

	INC	HL		;8AD2
	INC	HL		;8AD3
	LD	E,(HL)		;8AD4
	CALL	Z0087		;8AD5
	POP	DE		;8AD8
	CALL	Z0120		;8AD9
	PUSH	DE		;8ADC
	CALL	Z0121		;8ADD
	POP	HL		;8AE0
	CALL	Z0096		;8AE1
	jr	NZ,Z0122	;8AE4

	CALL	Z0043		;8AE7
	LD	B,06H		;8AEA
Z0123:	LD	HL,V_8D88H	;8AEC
	LD	A,(HL)		;8AEF
	SUB	B		;8AF0
	LD	(HL),A		;8AF1
	RET			;8AF2

Z0122:	LD	B,0FCH		;8AF3
	jr	Z0123		;8AF5

;Z0043:	LD	L,046H		;8AF9
Z0043:	LD	L,V_8D46H & 0FFH	;8AF9

	CALL	Z0124		;8AFB

;	LD	L,042H		;8AFE
	LD	L,V_8D42H & 0FFH	;8AFE

Z0124:	CALL	Z0121		;8B00
Z0120:	LD	(HL),E		;8B03
	INC	HL		;8B04
	LD	(HL),D		;8B05
	RET			;8B06

Z0121:	LD	C,L		;8B07
	LD	HL,(V_8D88H)	;8B08
	LD	E,(HL)		;8B0B
	INC	HL		;8B0C
	LD	D,(HL)		;8B0D
	INC	HL		;8B0E
	LD	(V_8D88H),HL	;8B0F
	LD	L,C		;8B12
	RET			;8B13

Z0119:	CP	021H		;8B14
;Z0119:	CP	'!'		;8B14
	jr	NZ,Z0125	;8B16

	POP	DE		;8B19
	EX	DE,HL		;8B1A
	LD	(V_8D4AH),HL	;8B1B
	EX	DE,HL		;8B1E
	CALL	Z0126		;8B1F
	RET	Z		;8B22

Z0052:	LD	HL,V_8D42H	;8B23
	CALL	Z0053		;8B26
	LD	HL,V_8D46H	;8B29
Z0053:	LD	E,(HL)		;8B2C
	INC	HL		;8B2D
	LD	D,(HL)		;8B2E
	LD	HL,(V_8D88H)	;8B2F
	DEC	HL		;8B32
	LD	(HL),D		;8B33
	DEC	HL		;8B34
	LD	(HL),E		;8B35
	LD	(V_8D88H),HL	;8B36
	RET			;8B39

Z0125:	CP	03BH		;8B3A
;Z0125:	CP	';'		;8B3A
	jr	NZ,Z0127	;8B3C

	POP	DE		;8B3F
	CALL	Z0126		;8B40
	RET	NZ		;8B43

	LD	SP,GAME_STACK	;8B44
	jp	Z0009		;8B47

Z0127:	CP	03EH		;8B4A
;Z0127:	CP	'>'		;8B4A
	jr	NZ,Z0128	;8B4C

	POP	DE		;8B4F
	EX	DE,HL		;8B50
	JP	(HL)		;8B51

Z0128:	CP	02EH		;8B52
;Z0128:	CP	'.'		;8B52
	jr	NZ,Z0129	;8B54

	POP	DE		;8B57
C_8B58:
	LD	D,E		;8B58
Z0136:	INC	D		;8B59
Z0130:	DEC	D		;8B5A
	RET	Z		;8B5B

	LD	A,SPACE		;8B5C
	CALL	PUTCH		;8B5E
	jr	Z0130		;8B61

Z0129:	CP	026H		;8B64
;Z0129:	CP	'&'		;8B64
	jr	NZ,Z0131	;8B66

	INC	HL		;8B69
	LD	A,(HL)		;8B6A
	DEC	HL		;8B6B
	CP	03DH		;8B6C
;	CP	'='		;8B6C
	jr	NZ,Z0131	;8B6E

	POP	DE		;8B71
	CALL	Z0126		;8B72
	RET	NZ		;8B75

	LD	HL,(V_8D7EH)	;8B76
	LD	(V_8D50H),HL	;8B79
	LD	(HL),0FFH	;8B7C
	RET			;8B7E

Z0131:	CP	024H		;8B7F
;Z0131:	CP	'$'		;8B7F
	jr	NZ,Z0132	;8B81

	POP	BC		;8B84
C_8B85:
	LD	A,E		;8B85
	jp	PUTCH		;8B86

Z0132:	CP	03FH		;8B89
;Z0132:	CP	'?'		;8B89
	jr	NZ,Z0133	;8B8B

	INC	HL		;8B8E
	LD	A,(HL)		;8B8F
	DEC	HL		;8B90
	CP	028H		;8B91
;	CP	'('		;8B91
	jp	NZ,Z0134	;8B93

	INC	HL		;8B96
	CALL	Z0057		;8B97
	LD	C,E		;8B9A
	POP	DE		;8B9B

prt_lno:
	PUSH	BC		;8B9C
	CALL	Z0135		;8B9D
	POP	BC		;8BA0
	LD	A,L		;8BA1
	ADD	A,C		;8BA2
	SUB	087H		;8BA3
	LD	D,A		;8BA5
	JP	M,STROUT	;8BA6

	CALL	Z0136		;8BA9
	jp	STROUT		;8BAC

Z0135:	LD	A,D		;8BAF
	OR	A		;8BB0
	JP	M,Z0137		;8BB1

Z0139:	jp	Z0138		;8BB4

Z0137:	CALL	C_8A5B		;8BB7
	CALL	Z0139		;8BBA
	DEC	HL		;8BBD
	LD	(HL),02DH	;8BBE
	RET			;8BC0

Z0133:	CP	03DH		;8BC1
;Z0133:	CP	'='		;8BC1
	jr	NZ,Z0140	;8BC3

	POP	DE		;8BC6
	EX	DE,HL		;8BC7
	LD	(V_8D7EH),HL	;8BC8
	EX	DE,HL		;8BCB
	LD	HL,0FF00H	;8BCC
	LD	(V_8D4AH),HL	;8BCF
	CALL	Z0008		;8BD2
	LD	(V_8D50H),HL	;8BD5
	jp	Z0007_1		;8BD8

Z0140:	LD	HL,(V_8D72H)	;8BDB
	CALL	Z0080		;8BDE

	CP	03AH		;8BE1
;	CP	':'		;8BE1
	jr	NZ,Z0141	;8BE3

	CALL	Z0084		;8BE6
	POP	DE		;8BE9
	LD	(HL),E		;8BEA
	RET			;8BEB

Z0141:	CALL	Z0082		;8BEC
	POP	DE		;8BEF
	jp	Z0120		;8BF0

Z0055:	LD	B,A		;8BF3
	CALL	CRLF		;8BF4
	LD	A,03FH		;8BF7
;	LD	A,'?'		;8BF7
	CALL	PUTCH		;8BF9
	LD	A,B		;8BFC
	CALL	PUTCH		;8BFD
	LD	A,SPACE		;8C00
	CALL	PUTCH		;8C02
	LD	HL,(V_8D42H)	;8C05
	LD	A,(line_buf)	;8C08	V_8D8A : srting buffer
	CP	(HL)		;8C0B
	jr	NZ,Z0142	;8C0C

	CALL	STROUT		;8C0F
	jp	Z0007_1		;8C12

Z0142:	CALL	Z0019		;8C15
	jp	Z0007_1		;8C18

Z0134:	CP	03FH		;8C1B
;Z0134:	CP	'?'		;8C1B
	jr	Z,Z0143		;8C1D

	CP	024H		;8C20
;	CP	'$'		;8C20
	jr	Z,Z0144		;8C22

	POP	DE		;8C25
C_8C26:
	CALL	Z0135		;8C26
	jp	STROUT		;8C29

Z0143:	LD	B,D		;8C2C
	CALL	C_8C32		;8C2D
Z0144:	POP	DE		;8C30

C_8C31:
	LD	B,E		;8C31

C_8C32:	LD	A,B		;8C32
	CALL	Z0146		;8C33
	LD	A,B		;8C36
	AND	0FH		;8C37
	jr	Z0147		;8C39

Z0146:	AND	0F0H		;8C3C
	RRCA			;8C3E
	RRCA			;8C3F
	RRCA			;8C40
	RRCA			;8C41
Z0147:	CP	0AH		;8C42
	JP	M,Z0148		;8C44

	ADD	A,07H		;8C47
Z0148:	ADD	A,030H		;8C49
	jp	PUTCH		;8C4B

num_in:
	call	STRIN
	ld	a, b
	or	a
	ret	nz
	push	hl
	ld	a, '0'
	ld	(hl), a
	inc	hl
	xor	a
	ld	(hl), a
	pop	hl
	ret

STRIN:
	LD	HL,line_buf		;V_8D8A : srting buffer
	ld	b, KBUF_SIZE - 1	; buffer size
	jp	LINEIN

CRLF:	LD	A,CR
	CALL	PUTCH
	LD	A,LF
	jp	PUTCH

C_8C96:
GET_PUTCH:
	ld	a, (sence_msk)
	or	a
	jr	z, GET_PUT

; key sence
	call	SENCE

	ld	a, (in_key)
	push	de
	ld	e, a
	xor	a
	ld	(in_key), a
	ld	a, e
	pop	de
	ret

GET_PUT:
	call	GETCH
	cp	' '
	ret	c		;skip echo back
	jp	PUTCH

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;
; I/O device (CP/M BDOS CALL)
;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
; get key data from console or file read buffer
;
wait_keyin:
	call	SENCE
	jr	nc, wait_keyin

GETCH:
	ld	a, (rw_sw)
	cp	1		; check reading mode
	jr	nz, key_input
;
; Get key data from load file

	call	GNB		; get next byte from read buffer
	jr	z, GETCH
	ld	(in_key), a

key_input:
	ld	a, (in_key)
	or	a
	jr	z, wait_keyin

	push	de
	ld	e, a
	xor	a
	ld	(in_key), a	; clear in_key
	ld	a, e
	pop	de
	ret

PUTCH:
	push	bc
	push	de
	push	hl
	ld	e, a
	ld	c, DCIO		;Direct Console I/O
	call	BDOS_CALL
	ld	a, e
	pop	hl
	pop	de
	pop	bc
	ret

SENCE:
	ld	a, (in_key)
	or	a
	jr	nz, key_exist

	push	bc
	push	de
	push	hl

; BDOS CALL

	ld	c, DCIO		;Direct Console I/O
	ld	e, 0ffh
	call	BDOS_CALL
	ld	(in_key), a
	pop	hl
	pop	de
	pop	bc
	or	a
	ret	z

key_exist:
	scf
	ret

; INPUT
;	HL : srting buffer
;	B :  end pointer offset
;		buffer size 80H -> B = 7fh : buffer end pointer
; OUTPUT : B : string size
;
LINEIN:
	push	hl
	push	de

	dec	b		; Delimiter area must be reserved
	xor 	a
	ld	(key_flg), a
	ld	c, a		; clear key count
	
gl00:
	call	GETCH
	ld	e, a		; copy key
	cp	CR
	jr	z, gle
	cp	LF
	jr	z, gle
	cp	BS
	jr	z, glb
	cp	DEL
	jr	z, glb
	cp	'"'
	jr	nz, gl001
	ld	a, (key_flg)
	xor	1
	ld	(key_flg), a
	ld	a, e		; restore key

gl001:	cp	' '
	jr	c, gl00
	and	80h
	jr	nz, gl00	; ignore a >= 80H

	ld	a, c		; get key count
	cp	b		; buffer full check
	jr	nc, gl00	; too long
	ld	a, e		; restore key
	call	PUTCH

	cp	'a'
	jr	c, gl1
	cp	'z'+1
	jr	nc, gl1

	ld	a, (key_flg)
	or	a
	ld	a, e		; restore key
	jr	nz, gl1
	and	0dfh		; make upper code

gl1:
	ld	(hl), a		; save key
	inc	hl		; inc key buffer address
	inc	c		; inc key count
	jr	gl00

glb:
	ld	a, c		; get key count
	and	a		; check first key?
	jr	z, gl00
	dec	c
	dec	hl
	ld	a, BS
	call	PUTCH
	ld	a,' '
	call	PUTCH
	ld	a, BS
	call	PUTCH
	jr	gl00

gle:
	ld	a, CR
	call	PUTCH
	ld	a, LF
	call	PUTCH
	xor	a
	ld	(hl), a		; save the Delimiter
	ld	b, c		; b: get string size

	pop	de
	pop	hl
	ret

; get 16bit hex from input char buffer
; output DE : 16bit address
hex_num:
	ld	d, 0
	CALL	Z0074
	jp	c, Z0075
	jp	fop_err
;
; check rw file option
;
chk_op:
	xor	a
	ld	(op_sw), a	; set text program mode (0)
chk_op1:
	ld	a, (hl)
	inc	hl
	cp	'/'
	jr	z, chk_nxt1

;	dec	c
	or	a
	jr	nz, chk_op1

	;no address specified
	ld	a, (rw_sw)
	dec	a			; check reading mode
	jr	z, rd_nop_mode		; read no option mode

	; write program, no address specified
	; >>filename
	ld	hl, (V_8D7EH)	; get '=' program start address
	ld	(st_adr), hl
	ld	hl, (V_8D50H)	; get '&' program end address
	ld	(ed_adr), hl
	ret
	
	; read program, no address specified. 2 patterns
	; 1) D:>GAME80IC filename
	; 2) <<filename
rd_nop_mode:
	ld	hl, (V_8D7EH)	; get '=' program start address
	ld	(V_8D50H), hl	; set '&' program end address
	ld	(hl), 0ffh	; clear program : &=0
	ret

chk_dollar:
	inc	hl
chk_dl:
	ld	a, (hl)		; get next character
	cp	'$'
	jr	nz, fop_err
	ret

chk_nxt1:
	ld	a, (hl)		; get next character
	cp	'B'
	jr	z, chk_nxt2
	cp	'P'
	jr	nz, fop_err
; /P
	call	chk_dollar
	
	ld	a, (rw_sw)	; rw_sw : 1 or '>'
	dec	a
	jr	nz, fop_err	; >>filename /Paddress  <= ERROR

	; specified program address with reading mode. 2 patterns
	; 1) D>GAME80IC filename /P<address(hex)>
	; 2) <<filename /P<address(hex)>
	call	hex_num
	; check over write GAME system area
	ld	hl, PROG_START-1
	sbc	hl, de
	jp	p, fop_err	; error! overwrite GAME SYSTEM area

	ld	(st_adr), de	; save load address
	ld	(V_8D7EH), de	; set system value '=' 
	ld	(V_8D50H), de	; set system value '&'
	ld	a, 0ffh
	ld	(de), a		; &=0 : clear program
	ret

; /B
chk_nxt2:
	call	chk_dollar
	
	ld	a, 1
	ld	(op_sw), a	; set binary mode
	call	hex_num
	ld	(st_adr), de	; save write start address

	ld	a, (rw_sw)
	dec	a
	; specified binary address with reading mode
	; <<filename /B<address(hex)>
	ret	z

	; specified binary address with writing mode
	; >>filename /B<start adr(hex)>,<end adr(hex)>
	ld	a, (hl)
	cp	','		; check end address
	jr	nz, fop_err
	call	chk_dollar

	call	hex_num
	inc	de		; save end address +1
	ld	(ed_adr), de	; save write end address
	ret

fop_err:
	xor	a
	ld	(op_sw), a	; set default. (load file is text)
	ld	(rw_sw), a	; clear r/w switch(no file accsess mode)
	jp	A_044

;	SET UP FILE 
;	OPEN THE FILE FOR INPUT
open_file:

	; set DMA to default buffer
	ld	de, BUF
	ld	c, SETDMA
	CALL	BDOS_CALL
	
	XOR	A		;ZERO TO ACCUM
	LD	(FCBCR),A	;CLEAR CURRENT RECORD
	ld	(pre_log), a	; clear previous data log

	LD	DE,FCB
	LD	C,OPENF
	CALL	BDOS_CALL
;	255 IN ACCUM IF OPEN ERROR
	CP	255		;255 IF FILE NOT PRESENT
	ld	a, (rw_sw)
	jr	nz, fl_opn_ok
	dec	a		; check writing mode
	jr	z, fop_err	; error if reading mode
	jr	mk_fl

;OK. FILE OPEN 
fl_opn_ok:
	dec	a
	jr	nz, del_f	; delete file if writing mode
	ld	(kbuf_p), a	; clear point
	LD	(RDP),A		;SET BUFFER POINTER TO 00H
	ret

del_f:
	LD	DE,FCB
	LD	C,DELF
	CALL	BDOS_CALL	; make file
; never errors
;	255 IN ACCUM IF MAKE ERROR
;	CP	255		;255 IF NO FILE PRESENT
;	jr	z, fop_err

mk_fl:
	LD	DE,FCB
	LD	C,MAKEF
	CALL	BDOS_CALL	; make file
;	255 IN ACCUM IF MAKE ERROR
	CP	255		;255 IF DISK FULL PRESENT
	jr	z, fop_err
	ret

;st_adr : program or binary start address
;ed_adr : write end address+1 (binary mode)
;op_sw  : 0: text(program). 1: binary
write_data:
	ld	a, (op_sw)
	or	a
	jr	z, wr_text
;
; write binary data
;

wr_lop:
	xor	a
	ld	(rem_num), a	; clear remain number
wr_lop1:
	ld	hl, (ed_adr)
	ld	bc, (st_adr)
	sbc	hl, bc
	jr	z, end_wr
	ld	a, h
	or	a
	jr	nz, w80h
	ld	a, l
	cp	80h
	jr	nc, w80h
	ld	(rem_num), a	; remain end writes data
	ld	b, h
	ld	c, l
	jr	less80h

w80h:
	ld	bc, 80H		; counter (128 bytes)
less80h:
	ld	hl, (st_adr)
	ld	de, BUF
	ldir			; *(DE++) = *(HL++)
	ld	(st_adr), hl
	ld	a, (rem_num)
	or	a
	jr	z, wr_drv

; fill null byte to end 80h boundary
	ld	c, a
	ld	a, 80h
	sub	c
	ld	c, a
	xor	a
rem_zero:
	ld	(de), a
	inc	de
	dec	c
	jr	nz, rem_zero
;
; write BUF to drive
;
wr_drv:
	call	wf_bdos
	jr	nz, end_wr1	; if get error then file close
	jr	wr_lop1

end_wr1:
	xor	a
	ld	(rw_sw), a	; if write file error then clear rw_sw
end_wr:	;close file
	ld	de, FCB
	ld	c, CLOSEF
	call	BDOS_CALL
	cp	255
	jp	z, fop_err
	ld	a, (rw_sw)
	or	a
	jp	z, fop_err	; write file error
	jp	G_READY

wf_bdos:
	ld	de, FCB
	ld	c, WRITEF
	call	BDOS_CALL
	or	a
	ret

;
; write program to file
;
wr_text:
	ld	a, 0h
	ld	(IBP), a
	ld	hl, (st_adr)
nxtline:
	ld	a, (hl)
	or	a
	jp	m, end_txtw
	ld	d, a
	inc	hl
	ld	e, (hl)
	ex	de, hl		; de: buffer, hl: line No. (hex)
	call	bin16_dec
	ex	de, hl		; hl: buffer

prog_lop:
	inc	hl
	ld	a, (hl)
	or	a
	jr	z, add_crlf
	call	WTXF
	jr	prog_lop

add_crlf:
	ld	a, CR
	call	WTXF
	ld	a, LF
	call	WTXF
	inc	hl
	jr	nxtline
	
end_txtw:
	ld	a, EOF_T	; 1AH

;
; input a : write character to file
;
WTXF:
	push	bc
	push	hl
	ld	iy, BUF

sav_char:
IBP	equ	sav_char+2	; INPUT BUFFER POINTER

	ld	(iy+0), a	; save char
	cp	EOF_T		; EOF END?
	jr	z, fil_1a
	call	cal_IBP
	jr	nz, ret_WTXF

	call	wf_bdos
	jr	nz, end_wr1	; if get error then file close

ret_WTXF:
	pop	hl
	pop	bc
	ret

fil_1a:
	ex	af, af'		;'
	call	cal_IBP
	jr	z, w_end
	ex	af, af'		;'
	jr	sav_char

w_end:
	call	wf_bdos
	jr	nz, end_wr1	; if get error then file close
	jr	end_wr

cal_IBP:
	ld	a, (IBP)
	inc	a
	and	7fh		; IBP : 1 - 7fh ZF=0 , 80h -> 00h ZF=1
	ld	(IBP), a
	ret

; input: hl : 16bit (1..32767)
;
; output : a: digit character
bin16_dec:
	push	de

	ld	ix, conv_t	; table 10000,1000,100,10,1
	xor	a
	ld	(st_off), a	; 0 - 4
	ld	c, 5		; digit counter
dg_lp:
	; de : 10000, 1000, 100, 10, 1
	ld	e, (ix+0)	; de = Subtract value (lower byte)
	ld	d, (ix+1)	; (upper byte)
	inc	ix
	inc	ix

	xor	a		; start a = 0
sb_lp:
	sbc	hl, de		; hl = hl - de
	jr	c, ov_fl	; check hl < de
	inc	a		; a = 1..9
	jr	sb_lp

ov_fl:	; a = 0..9
	add	hl, de		; adjust too much pull
	or	a
	jr	nz, store_chr

	ex	af, af'		;'
	ld	a, (st_off)
	or	a
	jr	z, skp_store
	ex	af, af'		;'

store_chr:
	or	30h		; make digit character
	call	WTXF		; output file
	ld	a, (st_off)
	inc	a
	ld	(st_off), a	; next store offset

skp_store:
	dec	c
	jr	nz, dg_lp

	pop	de
	ret

conv_t	dw	10000, 1000, 100, 10, 1

;
; Get next character data from the read buffer.
; If a CR and an LF appear consecutively, 
; outputs NULL for every character after the first one (the initial CR or LF).

GNB:	; GET NEXT BYTE
	PUSH	HL
	PUSH	DE
	PUSH	BC

	LD	A,(RDP)		; A : read pointer
	or	a
	jr	NZ, get_abdat

;	READ DISK, IF (RDP) = 0
	LD	DE,FCB
	LD	C,READF
	CALL	BDOS_CALL
	OR	A		;ZERO VALUE IF READ OK
	jr	nz, end_file	;jump to end_file, if A<>0
	; A=0 : read pointer = 0

get_abdat:
	ld	ix, BUF
rd_dat:
RDP	equ	rd_dat+2

	ld	e, (ix+0)	; get character data
	inc	a
	and	7fh
	ld	(RDP), a
	ld	a, (op_sw)
	or	a
	ld	a, e		; A = character data
	jr	nz, bin_e	; jump, if binary mode

txt_mode:
	; check ABSOLUTE CHARACTER
	cp	20h
	jr	nc, get_cdat	; >= 20h, text data?
	cp	EOF_T		; end text data?
	jr	z, end_file
	cp	CR
	jr	z, gnb_crlf
	cp	LF
	jr	z, gnb_crlf
;
; get binary data. error close file
;
bad_dat:
	call	CRLF
	jp	fop_err

;check >=7fh
get_cdat:
	cp	7fh
	jr	nc, bad_dat	; if >= 7fh, then binary data

	; ABSOLUTE CHARACTER is OK
	; BYTE IS IN THE ACCUMULATOR

gnb_e:
	ld	(pre_log), a	; replace previous log
	OR	A		; if ZF=1, NULL return
bin_e:
	POP	BC
	POP	DE
	POP	HL
	RET

gnb_crlf:
	ld	a, (pre_log)
	cp	CR		; check previous data is CR
	jr	z, ret_null
set_cr:
	ld	a, CR
	jr	gnb_e

ret_null:
	xor	a		; set null data
	jr	bin_e

;END OF DATA
end_file:
	xor	a
	ld	(rw_sw), a	;clear file read/write switch
	jr	set_cr

;
; Make fcb
;
make_fcb:
	push	hl
	call	fil_fcb		;Fill the FCB with 20H
	pop	hl
	; check load file
	ld	b, h
	ld	c, l
	inc	bc
	ld	a, (bc)
	inc	bc		; bc : file name pointer, if a=':'
	cp	':'
	ld	a, (hl)		; get drive char.
	jr	z, mk_drv
	ld	b, h
	ld	c, l
	ld	a, 40h		; drive is current
; bc = finename pointer
mk_drv:
	sub	40h		; get drive no.
	call	chk_acdrv	; check active drive
	jp	c, fop_err	; CF=1 error

	ld	de, FCB
	ld	(de), a		; save drive no.
	inc	de
	ld	h, b
	ld	l, c		; hl = filename pointer
;
; set filename to FCB
; hl = filename pointer
;
	ld	c, 8
sv_nxtc:	
	ld	a, (hl)
	inc	hl
	cp	'.'
	jr	z, st_ext
	cp	' '+1		; NULL or ' ' -> filename end?
	ret	c
	call	chk_namc	; file name character check
	ld	(de), a		; copy filename
	inc	de
	dec	c
	jr	nz, sv_nxtc
	inc	hl		; skip '.' point

; store EXT

st_ext:
	ld	c, 3
	ld	de, FCBFT	; de : ext point
st_ext1:
	ld	a, (hl)
	inc	hl
	cp	' '+1		; NULL or ' ' -> filename end?
	ret	c

	call	chk_namc	; file name character check
	ld	(de), a
	inc	de
	dec	c
	jr	nz, st_ext1
	ret
;
; file name character check
; input a : file name character
; output : CF=0 OK
;          CF=1 error
;

rsv_chr:	db "<>.,;:=?*[]"

chk_namc:
	push	hl
	push	bc

	cp	7fh
	jp	z, fop_err	;eliminate control code
	cp	'!'
	jp	c, fop_err	; CF=1 error
	
	ld	c, chk_namc - rsv_chr	; reserve char count
	ld	hl, rsv_chr
chk_ncl:
	cp	(hl)
	jp	z, fop_err	; much invalid char then error
	inc	hl
	dec	c
	jr	nz, chk_ncl
	pop	bc
	pop	hl
	ret
;
; Fill the FCB with 20H
;
fil_fcb:
	ld	hl, FCBFN
	ld	c, 11
	ld	a, ' '
fil_flop:
	ld	(hl), a
	inc	hl
	dec	c
	jr	nz, fil_flop
	xor	a
	ld	(hl), a		; clear ex (FCB+12 :FCBRL - logical extention No.)
	ld	hl, FCBCR
	ld	(hl), a		; clear cr (current record No.)
	ret
;
; input a = 0 - 10h : 0 = current drive. no error return
; RET : CF=1 not active or error
chk_acdrv:
	or	a
	ret	z
	cp	11h
	jr	nc, prm_err
	push	hl
	push	de
	push	bc
	push	af
	ld	c, GETLD	; Get Logged Drives
	call	BDOS_CALL	; ret: HL active drives bit pattern
	pop	af

	ld	b, a		; save a
	ld	c, a		; c : shit counter
	ld	a, l
	ex	af, af'		;' ;save af
ac_bchk:
	ex	af, af'		;' ;restore af
	srl	h		; register Right Logical (h:0bit -> CF)
	rra			; Rotate Right Acc. through carry 
				; (CF -> a:7bit, a:0bit -> CF)
	ex	af,af'		;af <-> af' ;save af
	dec	c
	jr	nz, ac_bchk
	ex	af, af'		;' ;restore f
	ld	a, b		; restore a
	pop	bc
	pop	de
	pop	hl
prm_err:
	ccf
	ret

;
; Load Binary file
;
read_bin:
	ld	hl, (st_adr)
bin_loop:
	call	GNB
	ld	e, a
	ld	a, (rw_sw)
	or	a
	ret	z
	
	ld	(hl), e
	inc	hl
	jr	bin_loop

;
; input 16digit. if '$' is nothing, then error
;
input_hex:
	call	STRIN
	ld	a, b
	or	a
	ret	z
	call	chk_dl		; check '$'
	push	hl
	CALL	Z0054
	pop	hl
	ld	a, b
	or	a
	RET

;	db	($ & 0FFF0H)+10H-$ dup(0FFH)

;---------------------------------------------------
;
; GAME80 COMPILER
;
;---------------------------------------------------
GAME80C_TOP:
	ld	hl, STR_1
	CALL	STROUT		; "**  GAME80 COMPILER **"
	CALL	CRLF

	ld	hl, (V_8D7EH)	; get current program start address
	LD	(V_12H),HL	; set default

	ld	hl, STR_2	; "GAME PROGRAM FROM($"
	CALL	STROUT
	LD	DE,(V_12H)	; get program start addr?
	LD	B,D
	CALL	C_8C32
	CALL	C_8C31		; 4HEX output
	LD	HL,STR_5
	CALL	STROUT		; ") = "

	PUSH	DE
	CALL	input_hex	; input address
	EX	DE,HL
	POP	DE
	jr	z, inp_staddr
	LD	(V_12H),HL

inp_staddr:
	ld	hl, STR_3
	CALL	STROUT		; "START ADRRESS($"

	LD	HL,(V_50H)
	LD	DE,0400H
	ADD	HL,DE
	LD	(V_2AH),HL
	EX	DE, HL
	LD	B,D
	CALL	C_8C32
	CALL	C_8C31		; 4HEX output
	LD	HL,STR_5
	CALL	STROUT		; ") = "
	PUSH	DE
	CALL	input_hex
	EX	DE,HL
	POP	DE
	jr	Z, inp_waddr
	LD	(V_2AH),HL

inp_waddr:
	LD	HL,STR_4
	CALL	STROUT		; "WORK AREA FROM($"

	LD	HL,(V_50H)
	EX	DE,HL
	LD	HL,010H
	ADD	HL,DE
	LD	(V_1CH),HL

	EX	DE,HL
	LD	B,D
	CALL	C_8C32
	CALL	C_8C31		; 4HEX output
	LD	(V_1CH),DE	; save default
	LD	HL,STR_5
	CALL	STROUT		; ") = "

	PUSH	DE
	CALL	input_hex
	EX	DE,HL
	POP	DE
	jr	Z,START_CPL
	LD	(V_1CH),HL

START_CPL:
	PUSH	DE
	LD	HL,02H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
A_001:	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_12H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_2AH)
	LD	(V_06H),HL
	LD	HL,01H
	LD	(V_24H),HL
	CALL	A_003
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_06H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_2AH)
	LD	(V_06H),HL
	LD	HL,V_06H
	LD	(V_0CH),HL
	PUSH	DE
	PUSH	DE
	LD	HL,02H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	POP	DE
	LD	A,(HL)
	INC	HL
	LD	H,(HL)
	LD	L,A
	LD	(V_12H),HL
	LD	HL,02H
	LD	(V_24H),HL
	CALL	A_003

	ld	hl, STR_6
	CALL	STROUT
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,(V_2AH)
	CALL	C_8A03		; DE = DE - HL
	LD	B,D
	CALL	C_8C32
	CALL	C_8C31		; 4HEX output

A_004:	; save start address to variable "`"
	LD	HL,V_2AH
	ld	a, (hl)
	ld	(V_44H), a
	inc	hl
	ld	a, (hl)
	ld	(V_44H+1), a
	
	LD	HL,STR_7
	CALL	STROUT
	LD	HL,(V_2AH)
	EX	DE,HL
	PUSH	DE
	LD	B,D
	CALL	C_8C32
	POP	DE
	CALL	C_8C31

A_006:	LD	HL,STR_8
	CALL	STROUT
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	CALL	C_8A03
	PUSH	DE
	LD	B,D
	CALL	C_8C32
	POP	DE
	CALL	C_8C31

A_008:	LD	HL,STR_9
	CALL	STROUT
	CALL	CRLF		; /

A_010:	LD	HL,STR_10
	CALL	STROUT
	call	CRLF
	jp	G_READY

A_003:	LD	HL,00H
	LD	(V_22H),HL
A_061:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,0100H
	CALL	C_8A0F
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	ADD	HL,DE
	LD	(V_30H),HL
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,080H
	CALL	C_8A03
	JP	M,A_012
	LD	HL,(V_22H)
	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,07FFFH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_22H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,G_READY
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0C3H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,G_READY
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	CALL	CRLF		; /
	RET

A_012:	CALL	CRLF		; /
	PUSH	DE
	LD	HL,05H
	POP	DE
	LD	C,L
	PUSH	BC
	LD	HL,(V_30H)
	EX	DE,HL
	POP	BC
	CALL	prt_lno

	LD	HL,05H		; .=5
	EX	DE,HL
	CALL	C_8B58		; tab
	LD	HL,(V_06H)
	EX	DE,HL
	PUSH	DE
	LD	B,D
	CALL	C_8C32
	POP	DE
	CALL	C_8C31
	LD	HL,05H		; .=5
	EX	DE,HL
	CALL	C_8B58		; tab
	LD	HL,(V_12H)
	EX	DE,HL
	PUSH	DE
	LD	B,D
	CALL	C_8C32
	POP	DE
	CALL	C_8C31
	LD	HL,(V_24H)
	EX	DE,HL
	LD	HL,01H
	CALL	C_8A03
	OR	E
	jr	NZ,A_013
	LD	HL,(V_22H)
	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_30H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_22H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_06H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_22H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_22H),HL
A_013:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_12H),HL
	PUSH	DE
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,020H
	CALL	C_8A03
	OR	E
	jr	Z,A_014
	jp	A_015
A_014:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	LD	(V_20H),HL
	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,023H
	CALL	C_8A03
	OR	E
	jr	NZ,A_016
	LD	HL,0C3H
	LD	(V_26H),HL
	jp	A_017
A_016:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,021H
	CALL	C_8A03
	OR	E
	jr	NZ,A_018
	LD	HL,0CDH
	LD	(V_26H),HL
	jp	A_017
A_018:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,05DH
	CALL	C_8A03
	OR	E
	jr	NZ,A_019
	jp	A_020
A_019:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,02FH
	CALL	C_8A03
	OR	E
	jr	NZ,A_021
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,CRLF
	LD	(V_38H),HL
	jp	A_022
A_021:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,022H
	CALL	C_8A03
	OR	E
	jr	NZ,A_023
	jp	A_024
A_023:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,03FH
	CALL	C_8A03
	OR	E
	jr	NZ,A_025
	jp	A_026
A_025:	PUSH	DE
	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,041H
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_027
	INC	E
A_027:	EX	DE,HL
	POP	DE
	EX	DE,HL
	PUSH	DE
	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,05AH
	EX	DE,HL
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_028
	INC	E
A_028:	EX	DE,HL
	POP	DE
	CALL	C_8A0F
	LD	A,E
	OR	D
	jr	Z,A_029
	jp	A_030
A_029:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,03BH
	CALL	C_8A03
	OR	E
	jr	NZ,A_031
	jp	A_032
A_031:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,040H
	CALL	C_8A03
	OR	E
	jr	NZ,A_033
	jp	A_034
A_033:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,02EH
	CALL	C_8A03
	OR	E
	jr	NZ,A_035
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,C_8B58
	LD	(V_38H),HL
	jp	A_036

A_035:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,03EH
	CALL	C_8A03
	OR	E
	jr	NZ,A_037
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_038
	LD	HL,(V_1AH)
	LD	(V_38H),HL
	jp	A_022
A_037:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,024H
	CALL	C_8A03
	OR	E
	jr	NZ,A_039
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,C_8B85
	LD	(V_38H),HL
	jp	A_036
A_039:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,027H
	CALL	C_8A03
	OR	E
	jr	NZ,A_040
	LD	HL,V_52H
	LD	(V_38H),HL
	jp	A_041
A_040:	LD	HL,(V_20H)
	EX	DE,HL
	LD	HL,020H
	CALL	C_8A03
	OR	E
	jr	NZ,A_042
	jp	A_043
A_042:	jp	A_044
A_038:	LD	HL,00H
	LD	(V_1AH),HL
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,024H
	CALL	C_8A03
	OR	E
	jr	NZ,A_045
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	jr	A_046
A_045:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,030H
	CALL	C_8A03
	EX	DE,HL
	LD	(V_0EH),HL
	PUSH	DE
	LD	HL,(V_0EH)
	EX	DE,HL
	LD	HL,00H
	CALL	C_8A03
	LD	DE,00H
	JP	P,A_047
	INC	E
A_047:	EX	DE,HL
	POP	DE
	EX	DE,HL
	PUSH	DE
	LD	HL,(V_0EH)
	EX	DE,HL
	LD	HL,09H
	EX	DE,HL
	CALL	C_8A03
	LD	DE,00H
	JP	P,A_048
	INC	E
A_048:	EX	DE,HL
	POP	DE
	ADD	HL,DE
	EX	DE,HL
	LD	A,E
	OR	D
	jr	Z,A_049
	RET
A_049:	LD	HL,(V_1AH)
	EX	DE,HL
	LD	HL,0AH
	CALL	C_8A0F
	LD	HL,(V_0EH)
	ADD	HL,DE
	LD	(V_1AH),HL
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	jr	A_045
A_046:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	PUSH	DE
	LD	HL,030H
	EX	DE,HL
	PUSH	DE
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,041H
	CALL	C_8A03
	LD	DE,00H
	JP	P,A_050
	INC	E
A_050:	EX	DE,HL
	POP	DE
	CALL	C_8A0F
	EX	DE,HL
	POP	DE
	CALL	C_8A03
	PUSH	DE
	LD	HL,037H
	EX	DE,HL
	PUSH	DE
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,039H
	EX	DE,HL
	CALL	C_8A03
	LD	DE,00H
	JP	P,A_051
	INC	E
A_051:	EX	DE,HL
	POP	DE
	CALL	C_8A0F
	EX	DE,HL
	POP	DE
	CALL	C_8A03
	EX	DE,HL
	LD	(V_0EH),HL
	PUSH	DE
	LD	HL,(V_0EH)
	EX	DE,HL
	LD	HL,00H
	CALL	C_8A03
	LD	DE,00H
	JP	P,A_052
	INC	E
A_052:	EX	DE,HL
	POP	DE
	EX	DE,HL
	PUSH	DE
	LD	HL,(V_0EH)
	EX	DE,HL
	LD	HL,0FH
	EX	DE,HL
	CALL	C_8A03
	LD	DE,00H
	JP	P,A_053
	INC	E
A_053:	EX	DE,HL
	POP	DE
	ADD	HL,DE
	EX	DE,HL
	LD	A,E
	OR	D
	jr	Z,A_054
	jr	A_055
A_054:	LD	HL,(V_1AH)
	EX	DE,HL
	LD	HL,010H
	CALL	C_8A0F
	LD	HL,(V_0EH)
	ADD	HL,DE
	LD	(V_1AH),HL
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	jp	A_046
A_055:	PUSH	DE
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,024H
	CALL	C_8A03
	OR	E
	jr	Z,A_056
	RET
A_056:	jp	A_057
A_131:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0D5H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	PUSH	DE
	LD	HL,02H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,0D1H
	CALL	C_8A03
	OR	E
	jr	NZ,A_058
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,02H
	CALL	C_8A03
	EX	DE,HL
	LD	(V_06H),HL
A_058:	RET
A_090:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0EBH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	PUSH	DE
	LD	HL,02H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,0EBH
	CALL	C_8A03
	OR	E
	jr	NZ,A_059
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,02H
	CALL	C_8A03
	EX	DE,HL
	LD	(V_06H),HL
A_059:	RET
A_043:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,00H
	CALL	C_8A03
	OR	E
	jr	NZ,A_060
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	jp	A_061
A_060:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,020H
	CALL	C_8A03
	OR	E
	jr	NZ,A_062
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	jr	A_043
A_062:	jp	A_014
A_015:	PUSH	DE
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,00H
	EX	DE,HL
	CALL	C_8A03
	JP	P,A_063
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	jr	A_015
A_063:	jp	A_061
A_017:	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03DH
	CALL	C_8A03
	OR	E
	jr	Z,A_064
	jr	A_065
A_064:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_066
	jp	A_043
A_020:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0C9H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	jp	A_043
A_065:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_067
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,07DH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,0CAH
	LD	(V_26H),HL
A_069:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,03DH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	CALL	A_066
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,02CH
	CALL	C_8A03
	OR	E
	jr	NZ,A_068
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	jr	A_069
A_068:	jp	A_043
A_066:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,02DH
	CALL	C_8A03
	OR	E
	jr	NZ,A_070
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_038
	LD	HL,07FFFH
	LD	(V_1AH),HL
	jr	A_071
A_070:	CALL	A_038
A_071:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_26H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	LD	HL,(V_24H)
	EX	DE,HL
	LD	HL,01H
	CALL	C_8A03
	OR	E
	jr	NZ,A_072
	RET

A_072:	PUSH	DE
	LD	HL,02H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	LD	(V_18H),HL
	LD	DE,00H
	CALL	A_073
A_073:	PUSH	DE
	LD	HL,(V_18H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_18H),HL
	PUSH	DE
	PUSH	DE
	LD	HL,(V_18H)
	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	POP	DE
	LD	A,(HL)
	INC	HL
	LD	H,(HL)
	LD	L,A
	EX	DE,HL
	LD	HL,(V_1AH)
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_074
	INC	E
A_074:	EX	DE,HL
	POP	DE
	POP	DE
	PUSH	DE
	CALL	C_8A03
	POP	DE
	POP	HL
	JP	M,A_076
	PUSH	HL
	JP	(HL)

A_076:	LD	HL,STR_11
	CALL	STROUT

	PUSH	DE
	LD	HL,(V_18H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	POP	DE
	LD	A,(HL)
	INC	HL
	LD	H,(HL)
	LD	L,A
	EX	DE,HL
	PUSH	DE
	LD	B,D
	CALL	C_8C32
	POP	DE
	CALL	C_8C31
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	PUSH	DE
	LD	HL,(V_18H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	POP	DE
	LD	A,(HL)
	INC	HL
	LD	H,(HL)
	LD	L,A
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	RET

A_024:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0C3H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_26H),HL
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_06H),HL
	LD	DE,00H
	CALL	A_079
A_079:	PUSH	DE
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	PUSH	DE
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,022H
	CALL	C_8A03
	OR	E
	LD	DE,00H
	jr	NZ,A_080
	INC	E
A_080:	EX	DE,HL
	POP	DE
	POP	DE
	PUSH	DE
	CALL	C_8A03
	POP	DE
	POP	HL
	JP	M,A_081
	PUSH	HL
	JP	(HL)

A_081:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,02100H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_26H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_26H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,07H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,03H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0CDH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,STROUT
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	jp	A_043

A_026:	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03DH
	CALL	C_8A03
	OR	E
	jr	Z,A_082
	jr	A_083
A_082:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,C_8C26
	LD	(V_38H),HL
	jp	A_036
A_083:	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03FH
	CALL	C_8A03
	OR	E
	jr	Z,A_084
	jr	A_085
A_084:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_086
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,042D5H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,02H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0CDH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,05H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,C_8C32
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0D1H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	LD	HL,C_8C31
	LD	(V_38H),HL
	jp	A_022
A_085:	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,024H
	CALL	C_8A03
	OR	E
	jr	Z,A_087
	jr	A_088
A_087:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,C_8C31
	LD	(V_38H),HL
	jp	A_036
A_088:	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,028H
	CALL	C_8A03
	OR	E
	jr	Z,A_089
	jp	A_044
A_089:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_067
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,04DH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,prt_lno
	LD	(V_38H),HL
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0C5H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	CALL	A_086
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0C1H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	jr	A_022
A_036:	CALL	A_086
A_022:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0CDH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_38H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	jp	A_043
A_134:	CALL	A_086
	CALL	A_090
	RET
A_157:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0E5H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	CALL	A_086
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0E1H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	RET
A_086:	CALL	A_067
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0EBH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
A_103:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	LD	(V_14H),HL
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,02DH
	CALL	C_8A03
	OR	E
	jr	NZ,A_091
	CALL	A_067
	LD	HL,C_8A03
	LD	(V_14H),HL
	jp	A_092
A_091:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,02AH
	CALL	C_8A03
	OR	E
	jr	NZ,A_093
	CALL	A_067
	LD	HL,C_8A0F
	LD	(V_14H),HL
	jp	A_092
A_093:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,02FH
	CALL	C_8A03
	OR	E
	jr	NZ,A_094
	CALL	A_067
	LD	HL,C_8A2C
	LD	(V_14H),HL
	jp	A_092
A_094:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,03DH
	CALL	C_8A03
	OR	E
	jr	NZ,A_095
	CALL	A_067
	LD	HL,0C2H
	LD	(V_14H),HL
	jp	A_096
A_095:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,03CH
	CALL	C_8A03
	OR	E
	jr	NZ,A_097
	jr	A_098
A_097:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,03EH
	CALL	C_8A03
	OR	E
	jr	NZ,A_099
	jp	A_100
A_099:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,02BH
	CALL	C_8A03
	OR	E
	jr	NZ,A_101
	jr	A_102
A_101:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	CALL	C_8A03
	EX	DE,HL
	LD	(V_12H),HL
	RET
A_102:	CALL	A_067
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,0EB19H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_06H),HL
	jp	A_103
A_098:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03EH
	CALL	C_8A03
	OR	E
	jr	NZ,A_104
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_067
	LD	HL,0CAH
	LD	(V_14H),HL
	jp	A_096
A_104:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03DH
	CALL	C_8A03
	OR	E
	jr	NZ,A_105
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_067
	LD	HL,0FAH
	LD	(V_14H),HL
	jr	A_106
A_105:	CALL	A_067
	LD	HL,0F2H
	LD	(V_14H),HL
	jp	A_096
A_100:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03DH
	CALL	C_8A03
	OR	E
	jr	NZ,A_107
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_067
	LD	HL,0FAH
	LD	(V_14H),HL
	jr	A_096
A_107:	CALL	A_067
	LD	HL,0F2H
	LD	(V_14H),HL
	jr	A_106
A_092:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0CDH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_14H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	jp	A_103
A_106:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0EBH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
A_096:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0CDH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,C_8A03
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,010H
	CALL	C_8A2C
	LD	HL,0CH
	CALL	C_8A03
	OR	E
	jr	NZ,A_108
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0B3H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
A_108:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,011H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,00H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_14H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,01CH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	jp	A_103
A_067:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	LD	(V_14H),HL
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	PUSH	DE
	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,030H
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_109
	INC	E
A_109:	EX	DE,HL
	POP	DE
	EX	DE,HL
	PUSH	DE
	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,039H
	EX	DE,HL
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_110
	INC	E
A_110:	EX	DE,HL
	POP	DE
	CALL	C_8A0F
	PUSH	DE
	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,024H
	CALL	C_8A03
	OR	E
	LD	DE,00H
	jr	NZ,A_111
	INC	E
A_111:	EX	DE,HL
	POP	DE
	ADD	HL,DE
	EX	DE,HL
	LD	A,E
	OR	D
	jr	Z,A_112
	jp	A_113
A_112:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,022H
	CALL	C_8A03
	OR	E
	jr	NZ,A_114
	jp	A_115
A_114:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,026H
	CALL	C_8A03
	OR	E
	jr	NZ,A_116
	PUSH	DE
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_1CH)
	ADD	HL,DE
	ADD	HL,DE
	POP	DE
	LD	A,(HL)
	INC	HL
	LD	H,(HL)
	LD	L,A
	LD	(V_1AH),HL
	jp	A_117
A_116:	PUSH	DE
	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,041H
	CALL	C_8A03
	LD	DE,00H
	JP	P,A_118
	INC	E
A_118:	EX	DE,HL
	POP	DE
	EX	DE,HL
	PUSH	DE
	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,05AH
	EX	DE,HL
	CALL	C_8A03
	LD	DE,00H
	JP	P,A_119
	INC	E
A_119:	EX	DE,HL
	POP	DE
	ADD	HL,DE
	EX	DE,HL
	LD	A,E
	OR	D
	jr	Z,A_120
	jp	A_121
A_120:	PUSH	DE
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,041H
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_122
	INC	E
A_122:	EX	DE,HL
	POP	DE
	EX	DE,HL
	PUSH	DE
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,05AH
	EX	DE,HL
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_123
	INC	E
A_123:	EX	DE,HL
	POP	DE
	CALL	C_8A0F
	LD	A,E
	OR	D
	jr	Z,A_124
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	jr	A_120
A_124:	PUSH	DE
	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,041H
	CALL	C_8A03
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,02H
	CALL	C_8A0F
	LD	HL,(V_0CH)
	ADD	HL,DE
	LD	(V_14H),HL
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03AH
	CALL	C_8A03
	OR	E
	jr	NZ,A_125
	jp	A_126
A_125:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,028H
	CALL	C_8A03
	OR	E
	jr	NZ,A_127
	jp	A_128
A_127:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,02AH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_14H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	RET
A_115:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	LD	(V_1AH),HL
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_12H),HL
	jr	A_117
A_113:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	CALL	C_8A03
	EX	DE,HL
	LD	(V_12H),HL
	CALL	A_038
	PUSH	DE
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,024H
	CALL	C_8A03
	OR	E
	jr	NZ,A_117
	RET
A_117:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,021H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_1AH)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	RET
A_126:	CALL	A_129
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,06ED1H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,026H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,04H
	ADD	HL,DE
	LD	(V_06H),HL
	jp	A_130
A_128:	CALL	A_129
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,0D119H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,0237EH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,02H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,06F66H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,06H
	ADD	HL,DE
	LD	(V_06H),HL
	jp	A_130
A_129:	LD	HL,(V_14H)
	LD	(V_34H),HL
	CALL	A_131
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_086
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,02AH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_34H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,019H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	RET
A_121:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,028H
	CALL	C_8A03
	OR	E
	jr	Z,A_132
	jr	A_133
A_132:	CALL	A_131
	CALL	A_134
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0D1H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
A_130:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,029H
	CALL	C_8A03
	OR	E
	jr	Z,A_135
	jp	A_044
A_135:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	RET
A_133:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,027H
	CALL	C_8A03
	OR	E
	jr	Z,A_136
	jr	A_137
A_136:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,0C5D5H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_06H),HL
	CALL	A_067
	CALL	A_090
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0CDH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,C_889E
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	CALL	A_090
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,0D1C1H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_06H),HL
	RET
A_137:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,025H
	CALL	C_8A03
	OR	E
	jr	Z,A_138
	jp	A_139
A_138:	CALL	A_067
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,02AH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,V_4EH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	RET
A_057:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0CDH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,C_8C96
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,06FH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,026H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	RET
A_139:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,02DH
	CALL	C_8A03
	OR	E
	jr	NZ,A_140
	CALL	A_141
	LD	HL,C_8A5B
	LD	(V_14H),HL
	jr	A_142
A_140:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,02BH
	CALL	C_8A03
	OR	E
	jr	NZ,A_143
	CALL	A_141
	LD	HL,C_8872
	LD	(V_14H),HL
	jr	A_142
A_143:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,023H
	CALL	C_8A03
	OR	E
	jr	NZ,A_144
	CALL	A_141
	LD	HL,C_8881
	LD	(V_14H),HL
	jr	A_142
A_144:	LD	HL,(V_14H)
	EX	DE,HL
	LD	HL,03FH
	CALL	C_8A03
	OR	E
	jr	NZ,A_145
	CALL	A_131
	LD	HL,C_8904
	LD	(V_14H),HL
	jr	A_142
A_145:	jp	A_044
A_141:	CALL	A_131
	CALL	A_067
	CALL	A_090
	RET
A_142:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0CDH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_14H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,0D1EBH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_06H),HL
	RET
A_030:	LD	HL,02H
	EX	DE,HL
	PUSH	DE
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,041H
	CALL	C_8A03
	EX	DE,HL
	POP	DE
	CALL	C_8A0F
	LD	HL,(V_0CH)
	ADD	HL,DE
	LD	(V_38H),HL
A_148:	PUSH	DE
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,041H
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_146
	INC	E
A_146:	EX	DE,HL
	POP	DE
	EX	DE,HL
	PUSH	DE
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,05AH
	EX	DE,HL
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_147
	INC	E
A_147:	EX	DE,HL
	POP	DE
	CALL	C_8A0F
	LD	A,E
	OR	D
	jr	Z,A_041
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	jr	A_148
A_041:	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03DH
	CALL	C_8A03
	OR	E
	jr	NZ,A_149
	jp	A_150
A_149:	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03AH
	CALL	C_8A03
	OR	E
	jr	NZ,A_151
	jr	A_152
A_151:	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,028H
	CALL	C_8A03
	OR	E
	jr	NZ,A_153
	jr	A_154
A_153:	jp	A_044
A_154:	CALL	A_155
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,019H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	jp	A_156
A_152:	CALL	A_155
	CALL	A_157
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,073H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	jp	A_158
A_155:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_086
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,029H
	CALL	C_8A03
	OR	E
	jr	Z,A_159
	jp	A_044
A_159:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,02AH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_38H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,019H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_12H),HL
	RET
A_150:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_134
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,022H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_38H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	jp	A_158
A_156:	CALL	A_157
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,073H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,023H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,02H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,072H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	jp	A_158
A_032:	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03DH
	CALL	C_8A03
	OR	E
	jr	Z,A_160
	jp	A_044
A_160:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,02H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_086
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	CALL	C_8A03
	EX	DE,HL
	LD	(V_06H),HL
	PUSH	DE
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,01CH
	CALL	C_8A03
	OR	E
	LD	DE,00H
	jr	NZ,A_161
	INC	E
A_161:	EX	DE,HL
	POP	DE
	EX	DE,HL
	PUSH	DE
	PUSH	DE
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	POP	DE
	LD	A,(HL)
	INC	HL
	LD	H,(HL)
	LD	L,A
	EX	DE,HL
	LD	HL,(V_06H)
	CALL	C_8A03
	OR	E
	LD	DE,00H
	jr	NZ,A_162
	INC	E
A_162:	LD	HL,01H
	ADD	HL,DE
	POP	DE
	CALL	C_8A0F
	LD	A,E
	OR	D
	jr	Z,A_163
	jp	A_164
A_163:	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,0B27BH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,0CAH
	LD	(V_26H),HL
	LD	HL,(V_30H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_1AH),HL
	CALL	A_071
	jp	A_043
A_034:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03DH
	CALL	C_8A03
	OR	E
	jr	NZ,A_165
	jp	A_166
A_165:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,011H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,00H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	jr	A_167
A_158:	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,02CH
	CALL	C_8A03
	OR	E
	jr	Z,A_168
	jp	A_043
A_168:	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_086
A_167:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0CDH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_06H)
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0D5H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	jp	A_043
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	PUSH	DE
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	EX	DE,HL
	LD	HL,03DH
	CALL	C_8A03
	OR	E
	jr	NZ,A_166
	jr	A_166
A_166:	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_12H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	LD	(V_38H),HL
	LD	HL,(V_12H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_12H),HL
	CALL	A_086
	CALL	A_090
	PUSH	DE
	LD	HL,(V_38H)
	EX	DE,HL
	LD	HL,041H
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_169
	INC	E
A_169:	EX	DE,HL
	POP	DE
	EX	DE,HL
	PUSH	DE
	LD	HL,(V_38H)
	EX	DE,HL
	LD	HL,05AH
	EX	DE,HL
	CALL	C_8A03
	LD	DE,00H
	JP	M,A_170
	INC	E
A_170:	EX	DE,HL
	POP	DE
	CALL	C_8A0F
	LD	A,E
	OR	D
	jr	Z,A_171
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,022H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,03H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,02H
	EX	DE,HL
	PUSH	DE
	LD	HL,(V_38H)
	EX	DE,HL
	LD	HL,041H
	CALL	C_8A03
	EX	DE,HL
	POP	DE
	CALL	C_8A0F
	LD	HL,(V_0CH)
	ADD	HL,DE
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
A_171:	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,0D5D1H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,02H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0CDH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,05H
	ADD	HL,DE
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,01H
	EX	DE,HL
	CALL	C_8A5B
	EX	DE,HL
	POP	DE
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,C_8A03
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0D1H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_06H),HL
	LD	HL,00H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0E1H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0FAH
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,01H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	ADD	HL,DE
	PUSH	HL
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,06H
	ADD	HL,DE
	EX	DE,HL
	POP	HL
	LD	(HL),E
	INC	HL
	LD	(HL),D
	LD	HL,04H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0E5H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,05H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	PUSH	HL
	LD	HL,0E9H
	EX	DE,HL
	POP	HL
	LD	(HL),E
	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,06H
	ADD	HL,DE
	LD	(V_06H),HL
	jp	A_043
A_164:	LD	HL,(V_06H)
	EX	DE,HL
	LD	HL,06H
	CALL	C_8A03
	EX	DE,HL
	LD	(V_06H),HL
	PUSH	DE
	LD	HL,03H
	EX	DE,HL
	LD	HL,(V_06H)
	ADD	HL,DE
	POP	DE
	LD	L,(HL)
	LD	H,00H
	LD	(V_26H),HL
	LD	HL,(V_30H)
	EX	DE,HL
	LD	HL,01H
	ADD	HL,DE
	LD	(V_1AH),HL
	CALL	A_071
	jp	A_043

A_044:	LD	HL,STR_12
	CALL	STROUT
	CALL	CRLF
	jp	G_READY

RDY_M:	DB	"*READY",CR, LF, 00H	;8C8D
opnmsg:	db	CR, "GAME80IC VER."
ver_no:	db	"04"
	db	" for CP/M-2.2", CR, LF, 00
STR_1:	db	"**  GAME80 COMPILER **",00H
STR_2:	DB	"PROGRAM FROM($",00H
STR_3:	DB	"START ADRRESS($",00H
STR_4:	db	"WORK AREA($",00h
STR_5:	db	") = ", 00h
STR_6:	DB	"CODE SIZE: $",00H
STR_7:	db	"($",00h
STR_8:	db	"-$", 00h
STR_9:	db	')',00h

STR_10:	db	"END",00h
STR_11:	db	"     ",00h
STR_12:	db	"ERROR",00h

prog_end:

RAM_B	equ	prog_end

	org	RAM_B

;-------------- CP/M--------------------------------------
kbuf_p:	ds	1
rem_num	ds	1	; file load flag, or write end bytes
pre_log	ds	1	; Previous data log
op_sw	ds	1	; 0: text(program). 1: binary
st_adr	ds	2	; program or binary start address
ed_adr	ds	2	; write end address (binary mode)
rw_sw	ds	1	; file read/write switch
			;   0   : off (no file access mode)
			;   1   : reading mode
			;   '>' : writing mode
st_off	ds	1
;---------------------------------------------------------
	
sence_msk:	ds	1
in_key:		ds	1
key_flg:	ds	1
line_buf:	ds	KBUF_SIZE	; V_8D8AH

GAME_WORK	equ	($ & 0FF00H)+100H

	org	GAME_WORK
	
; Variable 'A' - '_'
; offset = GAME_WORK + ((name of variable) & 3FH + 2 ) * 2
; ex. offset of variable 'A' = GAME_WORK + (41H & 3FH + 2) * 2
;                            = GAME_WORK + 6
;	
;					:offset
	ds	2	; unused	:00h
	ds	2	; unused	:02h
	ds	2	; variable '@'	:04h
V_06H	ds	2	; variable 'A'	:06h
	ds	2	; variable 'B'	:08h
	ds	2	; variable 'C'	:0Ah
V_0CH	ds	2	; variable 'D'	:0Ch
V_0EH	ds	2	; variable 'E'	:0Eh
	ds	2	; variable 'F'	:10h
V_12H	ds	2	; variable 'G'	:12h
V_14H	ds	2	; variable 'H'	:14h
	ds	2	; variable 'I'	:16h
V_18H	ds	2	; variable 'J'	:18h
V_1AH	ds	2	; variable 'K'	:1Ah
V_1CH	ds	2	; variable 'L'	:1Ch
	ds	2	; variable 'M'	:1Eh
V_20H	ds	2	; variable 'N'	:20h
V_22H	ds	2	; variable 'O'	:22h
V_24H	ds	2	; variable 'P'	:24h
V_26H	ds	2	; variable 'Q'	:26h
	ds	2	; variable 'R'	:28h
V_2AH	ds	2	; variable 'S'	:2Ah
	ds	2	; variable 'T'	:2Ch
	ds	2	; variable 'U'	:2Eh
V_30H	ds	2	; variable 'V'	:30h
	ds	2	; variable 'W'	:32h
V_34H	ds	2	; variable 'X'	:34h
	ds	2	; variable 'Y'	:36h
V_38H	ds	2	; variable 'Z'	:38h
V_3AH	ds	2	; variable '['	:3Ah	; compiler start address
V_3CH	ds	2	; variable '\'	:3Ch	; Top address of the program area
V_3EH	ds	2	; variable ']'	:3Eh
	ds	2	; variable '^'	:40h
;
; system variables
;
;					;offset
V_8D42H:	ds	2	; '_'	:42h
V_44H		ds	2	; '`'	:44h	;start address of compiled program
V_8D46H:	ds	2	; '!'	:46h
		ds	2	; '"'	:48h
V_8D4AH		ds	2	; '#'	:4Ah
		ds	2	; '$'	:4Ch
V_4EH:
V_8D4EH:	ds	2	; '%'	:4Eh
V_50H:
V_8D50H:	ds	2	; '&'	:50h
V_52H:
V_8D52H:	ds	2	; '''	:52h
		ds	2	; '('	:54h
		ds	2	; ')'	:56h
V_8D58H:	ds	2	; '*'	:58h
V_8D5AH:	ds	2	; '+'	:5Ah
		ds	2	; ','	:5Ch
		ds	2	; '-'	:5Eh
		ds	2	; '.'	:60h
		ds	2	; '/'	:62h
		ds	2	; '0'	:64h
		ds	2	; '1'	:66h
V_8D68H		ds	2	; '2'	:68h
V_8D6AH:	ds	2	; '3'	:6Ah
		ds	2	; '4'	:6Ch
		ds	2	; '5'	:6Eh
V_8D70H:	ds	2	; '6'	:70h
V_8D72H:	ds	2	; '7'	:72h
V_8D74H:	ds	2	; '8'	:74h
V_8D76H:	ds	2	; '9'	:76h
		ds	2	; ':'	:78h
		ds	2	; ';'	:7Ah
		ds	2	; '<'	:7Ch
V_8D7EH:	ds	2	; '='	:7Eh   program start point
		ds	2	; '>'	:80h
		ds	2	; '?'	:82h
		ds	2	; unused:84h
		ds	1	; unused:86h
V_8D87H:	ds	1	; 	:87h
V_8D88H:	ds	2	; 	:88h
work_end:
	
PRG_START	equ	GAME_WORK + 100h

	org	PRG_START

PROG_START:

	END
