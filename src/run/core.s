; The run-time: what every compiled program needs beside it.
; core.s: beginning and end, procedures, whole numbers, errors, the heap.
;
; A whole number is in A (low) and X (high), called AX here.  R and L are two more in the zero page.  Reals: real.s.
; The stack of the 65C02 has only 256 bytes, so parameters, variables of procedures and strings under way are on another one, which grows
; upwards from the end of the program (SP).  The heap grows downwards from the global variables.

SP      = $10                   ; the next free byte
BP      = $14                   ; (of level 2)
DISP    = $12                   ; DISP + 2 * level: where the variables of the procedure at that level are (levels 1 to 7)
P1      = $22
P2      = $24
P3      = $26
R       = $28
L       = $2A
W       = $2C                   ; work of one routine, never kept over a call of another
W2      = $2E
LH      = $30                   ; a whole number of four bytes in hand;  or
LA      = $38                   ; (the left one)
FAC     = $30                   ; the real in hand: exponent, five bytes of the fraction from the lowest, sign
FM      = $31
FS      = $36
ARG     = $38                   ; the other one
AM      = $39
AS      = $3E
Q       = $40                   ; ten bytes of work for reals
T       = $4A                   ; eight more
HEAP    = $52                   ; the lowest byte that the heap uses
SPILL   = $54                   ; where parts of the 65C02's stack were put aside
TICK    = $56
STOPPED = $57
OUTSTR  = $58                   ; $80: letters go to STRBUF, not to the screen
INPOS   = $59
INLEN   = $5A
FREE    = $5B                   ; pieces given back with dispose
RES     = $5D
SEED    = $5F                   ; four bytes
SETP    = $63
LINE    = $0200                 ; the line that read is at: 128 bytes

CODE    = $2000                 ; compiled programs begin here

MULA    = $DE00                 ; the K2 multiplies and divides by itself
MULB    = $DE02
DIVD    = $DE04
DIVN    = $DE06
PROD    = $DE10
QUOT    = $DE14
REST    = $DE16

        .org $0280
; what the caller fills in, and what it finds afterwards
rt_main:        .word 0         ; the first instruction
rt_codeend:     .word 0
rt_data:        .word 0         ; the global variables, up to rt_top
rt_top:         .word 0
rt_error_code:  .byte 0         ; 0: ended well
rt_error_io:    .byte 0         ; 1: it was reading that went wrong
rt_error_at:    .word 0         ; the instruction
rt_error_block: .byte 0         ; and the block it is in, 0: not in one of these:
rt_far_low:     .byte 38        ; code of units, seen at $A000 while it runs: in the blocks from here to 37,
rt_far_pic:     .byte 0         ; and in so many from 16 on
        .export far,iores,boot,rt_main,rt_codeend,rt_data,rt_top,rt_error_code,rt_error_io,rt_error_at,rt_error_block,rt_far_low,rt_far_pic,farcall,CODE,SP,HEAP,DISP,P1,P2,R,L,LH,T,TICK,OUTSTR,STOPPED
        .export room,big,run,halt,poll,enter,leave,leavestr,enter0,enter2,enterb,enterw,enterz,leave2,leavep,mul,div,mod,udiv,umod,shl,shr,index,indexb,openix,addhw,err90,rterror,range,new,dispose,mark,release,memavail
        .export random,frandom,randomize,fillchar,move,pushval,copy,negate,push1,push2,swapr,lld,lst,lpush,i2lpush,u2lpush,i2l,u2l,lbin,qmul,qdiv,forup,fordown,uforup,ufordown,locadr,put1,put2,putr,count,inc1,inc2,dec1,dec2

; and where the compiler in its own language finds the files of the run-time that it runs on, which may be another one than that which it makes programs for
        .word p_fopen,STRBUF,STREAM
; for the unit Folders: where names without a / in front are, and what is 5 when the program was started from the card
        .word FOLDER,k_home

run:    ldx #$F7
        txs
        lda rt_data                     ; the global variables begin as zeros
        sta P1
        sta HEAP
        lda rt_data+1
        sta P1+1
        sta HEAP+1
@clr:   lda P1
        cmp rt_top
        lda P1+1
        sbc rt_top+1
        bcs @go
        lda #0
        sta (P1)
        inc P1
        bne @clr
        inc P1+1
        bra @clr
@go:    lda rt_codeend
        sta SP
        lda rt_codeend+1
        sta SP+1
        stz deep
        ldy #G_BEGIN
        jsr far
        ldy #F_BEGIN
        jsr far
        jsr p_start
        jsr room
        jmp (rt_main)

; a program that was put on the card begins here (x_save in farfiles.s)
boot:   ldx #$FF
        txs
        stz deep
        ldy #F_BOOT
        jsr far
        jsr k_run
        ldy #F_AFTER
        jmp far

halt:   jsr finish
        jmp p_exit

; ---- errors ----
; The place is the last call that the program itself made: the 65C02's stack still knows it.
err90:  lda #$90
rterror: sta rt_error_code
        sta excode
        ldy handler+1                   ; is it inside of a try?  RUN/STOP is no mistake
        beq @tell
        cmp #$C0
        beq @tell
        stz excobj
        stz excobj+1
        jmp caught
@tell:  tsx
        lda deep                        ; somewhere in far.s: the program is behind that
        beq @next
        tax
        inx
        inx
        stz deep
        lda #RUNS_IN
        sta SLOT1
@next:  inx
        cpx #$FF
        beq @none
        sec
        lda $0100,x                     ; a call puts the address of its third byte there
        sbc #2
        sta P1
        lda $0101,x
        sbc #0
        sta P1+1
        cmp #>CODE
        bcc @next
        stz rt_error_block
        lda P1
        cmp rt_codeend
        lda P1+1
        sbc rt_codeend+1
        bcc @ours
        lda rt_top+1                    ; or in the block that is seen at $A000
        cmp #$A0
        bne @next
        lda P1+1
        cmp #$A0
        bcc @next
        cmp #$C0
        bcs @next
        lda SLOT5
        sta rt_error_block
@ours:  lda (P1)
        cmp #$20
        bne @next
        ldy #2
        lda (P1),y
        cmp #>CODE
        bcs @next
@none:  lda P1
        sta rt_error_at
        lda P1+1
        sta rt_error_at+1
        bra halt

; Every loop comes by here now and then: is it to stop?
poll:   pha
        phx
        phy
        jsr p_poll
        ply
        plx
        pla
        bit STOPPED
        bmi stop
        rts
stop:   lda #$C0                        ; not an error of the program's: somebody pressed RUN/STOP
        bra rterror

; ---- the block that is only there when it is called (far.s): Y says what of it, A and X go there and come back ----
F_SQRT   = 0
F_EXP    = 2
F_LN     = 4
F_SIN    = 6
F_COS    = 8
F_ARCTAN = 10
F_WREAL  = 12
F_TOREAL = 14
F_BEGIN  = 16
F_OPEN   = 18
F_CLOSE  = 20
F_FLUSH  = 22
F_ERASE  = 24
F_RENAME = 26
F_OLDNAME= 28
F_EOF    = 30
F_EOLN   = 32
F_POS    = 34
F_SIZE   = 36
F_SEEK   = 38
F_PUT    = 40
F_GET    = 42
F_LEFT   = 44
F_SKIP   = 46
F_CHAR   = 48
F_WORD   = 50
F_LINE   = 52
F_ALL    = 54
F_INCLUDE = 56
F_KREAL = 58
F_SCREEN = 60
F_CLAIM = 62
F_KOPEN = 64
F_KREAD = 66
F_KSHUT = 68
F_TEXTCOLOR = 70
F_GROUND = 72
F_WINDOW = 74
F_SAVE = 76
F_BOOT = 78
F_AFTER = 80
F_GOTOXY = 82
F_EVENT = 84
F_CURSOR = 86
F_DELAY = 88
F_CLRSCR = 90
F_CLREOL = 92
F_RDLINE = 94
F_DIV = 96
; and those in gfx.s
G_GRAPH = $80+0
G_TEXT = $80+2
G_CLEAR = $80+4
G_PLOT = $80+6
G_DRAW = $80+8
G_CIRCLE = $80+10
G_BOX = $80+12
G_DOT = $80+14
G_COLOUR = $80+16
G_LOAD = $80+18
G_SPRITE = $80+20
G_HIDE = $80+22
G_SOUND = $80+24
G_QUIET = $80+26
G_JOY = $80+28
G_KEY = $80+30
G_FRAME = $80+32
G_BEGIN = $80+34
G_END = $80+36
; and those in long.s
L_ADD = $80+$26
L_SUB = $80+$28
L_MUL = $80+$2A
L_DIV = $80+$2C
L_MOD = $80+$2E
L_UDIV = $80+$30
L_UMOD = $80+$32
L_AND = $80+$34
L_OR = $80+$36
L_XOR = $80+$38
L_SHL = $80+$3A
L_SHR = $80+$3C
L_CMP = $80+$3E
L_NEG = $80+$40
L_NOT = $80+$42
L_ABS = $80+$44
L_INC = $80+$46
L_DEC = $80+$48
L_QADD = $80+$4A
L_QSUB = $80+$4C
L_QMUL = $80+$4E
L_QDIV = $80+$50
L_QCMP = $80+$52
L_2F = $80+$54
L_U2F = $80+$56
L_Q2F = $80+$58
L_Q82F = $80+$5A
L_F2L = $80+$5C
L_F2LR = $80+$5E
L_F2Q = $80+$60
L_F2Q8 = $80+$62
L_Q8TOQ = $80+$64
L_QTOQ8 = $80+$66
L_ITOQ = $80+$68
L_QTRUNC = $80+$6A
L_QROUND = $80+$6C
L_WLONG = $80+$6E
L_WULONG = $80+$70
L_WQ = $80+$72
L_PARSE = $80+$74
L_WINTW = $80+$76
L_MIX = $80+$78
L_QDIV8 = $80+$7A
L_INSLINE = $80+$7C
L_DELLINE = $80+$7E
big:    sty HJOB                        ; the large heap: heap.s, Y says what of it
        ldy #$64
far:    sta @a+1
        tya
        and #$7F
        sta @go+1
        stx @x+1
        lda SLOT1
        pha
        lda #H_BLOCK
        ldx #$20
        cpy #$64
        beq @f
        lda #FARS
        cpy #$80
        bcc @f
        lda #G_BLOCK
        ldx #$30
        cpy #L_ADD
        bcc @f
        lda #L_BLOCK
        ldx #$37
@f:     sta SLOT1
        stx @go+2
        lda deep
        pha
        bne @a                          ; (this was called from there already)
        tsx                             ; (for rterror)
        stx deep
@a:     lda #0
@x:     ldx #0
        jsr @go
        sta @b+1
        pla
        sta deep
        pla
        sta SLOT1
@b:     lda #0
        rts
@go:    jmp ($2000)
deep:   .byte 0
heap_on: .byte 0
jvar:   .word 0                         ; an array that is being made of two
notes:  .word 0                         ; the innermost procedure that has texts: heap.s

; What stands for a procedure in another block:  jsr farcall  .byte the block  .word where in it.  It gets A and X and gives them back.
farcall: ply
        sty P1
        ply
        sty P1+1
        ldy SLOT5
        phy
        pha
        ldy #1
        lda (P1),y
        sta SLOT5
        iny
        lda (P1),y
        sta @go+1
        iny
        lda (P1),y
        sta @go+2
        pla
        jsr @go
        ply
        sty SLOT5
        rts
@go:    jmp $A000

; is there still room between the stack and the heap?
room:   clc
        lda SP+1
        adc #2                          ; one string under way, and some more
        cmp HEAP+1
        bcc @ok
        lda #$FF
        jmp rterror
@ok:    rts

; ---- procedures ----
; What a procedure has on the stack:  its parameters, the caller's DISP entry, its variables.
; jsr enter   .byte its DISP entry   .word bytes of parameters   .word bytes of variables + 2
; or, for one at level 2 whose two numbers fit:   lda #bytes of parameters   ldy #bytes of variables + 2   jsr enter2      (enter0: no parameters)
; or, when it has neither:   jsr enterz      it leaves with an rts
enter:  pla
        sta P1
        pla
        sta P1+1
        ldy #1
        lda (P1),y
        tax
        lda 0,x
        sta (SP)
        lda 1,x
        sta (SP),y
        iny
        sec
        lda SP
        sbc (P1),y
        sta 0,x
        iny
        lda SP+1
        sbc (P1),y
        sta 1,x
        iny
        clc
        lda SP
        adc (P1),y
        sta SP
        iny
        lda SP+1
        adc (P1),y
        sta SP+1
        bcs efull2
        lda P1
        adc #5
        tax
        lda P1+1
        adc #0
        pha
        phx
enterz: clc
        lda SP+1
        bra entered
; the last parameter is still in A, or in AX, and there is no room for it yet:
enterb: sta (SP)                        ; ldx #bytes of the others   ldy #bytes of variables + 3   jsr enterb
        stx P1
        sty P1+1
        ldy #1
        lda BP
        sta (SP),y
        iny
        lda BP+1
        sta (SP),y
        bra enterc
enterw: sta P1                          ; sta (SP)   lda #bytes of the others   ldy #bytes of variables + 4   jsr enterw
        sty P1+1
        txa
        ldy #1
        sta (SP),y
        iny
        lda BP
        sta (SP),y
        iny
        lda BP+1
        sta (SP),y
        bra enterc
enter0: lda #0
enter2: sta P1
        sty P1+1
        lda BP
        sta (SP)
        ldy #1
        lda BP+1
        sta (SP),y
enterc: sec
        lda SP
        tax
        sbc P1
        sta BP
        lda SP+1
        sbc #0
        sta BP+1
        clc
        txa
        adc P1+1
        sta SP
        lda SP+1
        adc #0
        sta SP+1
entered: adc #2                         ; is there room?
        cmp HEAP+1
        bcs efull
        tsx
        cpx #$60
        bcc easide
eticks: dec TICK
        beq @p
        rts
@p:     jmp poll
efull:  plx                             ; (the place is where it was called)
        plx
efull2: lda #$FF
        jmp rterror
; the 65C02's stack is nearly full: put it aside, as: pointer, where the piece before is, the bytes
easide: pla
        sta P1
        pla
        sta P1+1
        tsx
        txa
        sta (SP)
        ldy #1
        lda SPILL
        sta (SP),y
        iny
        lda SPILL+1
        sta (SP),y
        iny
@a:     lda $0101,x
        sta (SP),y
        iny
        inx
        cpx #$FF
        bne @a
        lda SP
        sta SPILL
        lda SP+1
        sta SPILL+1
        tya
        clc
        adc SP
        sta SP
        bcc @b
        inc SP+1
@b:     ldx #$FF
        txs
        lda #>broken-1                  ; this procedure will leave to there
        pha
        lda #<broken-1
        pha
        lda P1+1
        pha
        lda P1
        pha
        bra eticks

; and bring it back
broken: sta RES
        stx RES+1
        stz P3
back:   lda (SPILL)
        tax
        txs
        ldy #3
@c:     lda (SPILL),y
        sta $0101,x
        iny
        inx
        cpx #$FF
        bne @c
        ldy #1
        lda (SPILL),y
        pha
        iny
        lda (SPILL),y
        sta SPILL+1
        pla
        sta SPILL
        bit P3
        bmi @c2
        lda RES
        ldx RES+1
        rts
@c2:    jmp spilled                     ; (objects.s)

; ldy #bytes of parameters   jmp leave2       the quick one.  leavep: of a procedure, that gives nothing back
leave2: sta RES
        stx RES+1
        lda BP
        sta SP
        ldx BP+1
        stx SP+1
        lda (SP),y
        sta BP
        iny
        lda (SP),y
        sta BP+1
        lda RES
        ldx RES+1
        rts
leavep: lda BP
        sta SP
        ldx BP+1
        stx SP+1
        lda (SP),y
        sta BP
        iny
        lda (SP),y
        sta BP+1
        rts

; jsr leave   .byte its DISP entry   .word bytes of parameters        keeps AX and the real in hand
leave:  sta RES
        stx RES+1
        pla
        sta P1
        pla
        sta P1+1
        stz P3
unwind: ldy #1
        lda (P1),y
        tax
        iny
        clc
        lda 0,x
        adc (P1),y
        sta P2
        iny
        lda 1,x
        adc (P1),y
        sta P2+1
        lda 0,x
        sta SP
        lda 1,x
        sta SP+1
        lda (P2)
        tay
        lda P3
        bne @str
@old:   sty 0,x
        ldy #1
        lda (P2),y
        sta 1,x
        lda RES
        ldx RES+1
        rts
; a function that gives a string: it is behind the parameters; it goes to where they began, as a string under way
@str:   sty RES
        iny                             ; (any value: Y is set below)
        ldy #1
        lda (P2),y
        sta RES+1
        ldy #4
        clc
        lda SP
        adc (P1),y
        sta P2
        iny
        lda SP+1
        adc (P1),y
        sta P2+1
        lda RES
        sta 0,x
        lda RES+1
        sta 1,x
        lda (P2)
        sta (SP)
        tax
        beq @e
        ldy #1
@m:     lda (P2),y
        sta (SP),y
        iny
        dex
        bne @m
@e:     inc SP+1
        rts
; the same, and .word where the string is
leavestr: pla
        sta P1
        pla
        sta P1+1
        lda #1
        sta P3
        bra unwind

; ---- whole numbers ----
mul:    sta MULA                        ; AX * R
        stx MULA+1
        lda R
        sta MULB
        lda R+1
        sta MULB+1
        lda PROD
        ldx PROD+1
        rts

divide: sta L                           ; AX / R, without signs
        stx L+1
        lda R
        ora R+1
        beq @zero
        lda L+1
        sta W+1                         ; the rest has the sign of the left one
        eor R+1
        sta W
        bit L+1
        bpl @a
        sec
        lda #0
        sbc L
        sta L
        lda #0
        sbc L+1
        sta L+1
@a:     bit R+1
        bpl @b
        sec
        lda #0
        sbc R
        sta R
        lda #0
        sbc R+1
        sta R+1
@b:     lda R
        sta DIVD
        lda R+1
        sta DIVD+1
        lda L
        sta DIVN
        lda L+1
        sta DIVN+1
        rts
@zero:  lda #$02
        jmp rterror
udiv:   jsr udivide                     ; the same for numbers from 0 to 65535
        lda QUOT
        ldx QUOT+1
        rts
umod:   jsr udivide
        lda REST
        ldx REST+1
        rts
udivide: sta DIVN
        stx DIVN+1
        lda R
        sta DIVD
        ora R+1
        beq @zero
        lda R+1
        sta DIVD+1
        rts
@zero:  lda #$02
        jmp rterror
div:    jsr divide
        lda QUOT
        ldx QUOT+1
        bit W
        bmi negate
        rts
mod:    jsr divide
        lda REST
        ldx REST+1
        bit W+1
        bmi negate
        rts
negate: eor #$FF
        clc
        adc #1
        pha
        txa
        eor #$FF
        adc #0
        tax
        pla
        rts

shl:    ldy R+1
        bne shnone
        ldy R
        beq @done
        cpy #8
        bcs @much
        stx W
@n:     asl
        rol W
        dey
        bne @n
        ldx W
@done:  rts
@much:  tax                             ; eight at once, and the others
        lda #0
        jsr sheight
        bra shl
shnone: lda #0                          ; 256 or more
        tax
shdone: rts
sheight: pha
        tya
        sbc #8
        sta R
        pla
        rts
shr:    ldy R+1
        bne shnone
        ldy R
        beq shdone
        cpy #8
        bcs @much
        stx W
@n:     lsr W
        ror
        dey
        bne @n
        ldx W
        rts
@much:  txa
        ldx #0
        jsr sheight
        bra shr

; jsr index   .word lowest   .word how many   .word size of one        AX: from an index to how far in
index:  ply
        sty P1
        ply
        sty P1+1
        jsr times
        lda PROD
        ldx PROD+1
        jmp (P1)

; the same and .word base         AX: base + how far in
indexb: ply
        sty P1
        ply
        sty P1+1
        jsr times
        ldy #1
        clc
        lda (P1)
        adc PROD
        sta W
        lda (P1),y
        adc PROD+1
        tax
        clc
        lda P1
        adc #2
        sta P1
        bcc @k
        inc P1+1
@k:     lda W
        jmp (P1)

times:  ldy #1
        sec
        sbc (P1),y
        sta W
        iny
        txa
        sbc (P1),y
        tax
        iny
        lda W
        cmp (P1),y
        iny
        txa
        sbc (P1),y
        bcs @bad
        lda W
        sta MULA
        stx MULA+1
        iny
        lda (P1),y
        sta MULB
        iny
        lda (P1),y
        sta MULB+1
        lda P1
        clc
        adc #7
        sta P1
        bcc @j
        inc P1+1
@j:     rts
@bad:   pla
        pla
noix:   lda P1+1
        pha
        lda P1
        pha
        jmp err90

; jsr openix   .byte its DISP entry   .word where the highest index is, behind that       is AX from 0 to there?  keeps AX
openix: ply
        sty P1
        ply
        sty P1+1
        sta W
        ldy #1
        lda (P1),y
        sta P2
        stz P2+1
        clc
        iny
        lda (P2)
        adc (P1),y
        pha
        ldy #1
        lda (P2),y
        ldy #3
        adc (P1),y
        sta P2+1
        pla
        sta P2
        ldy #1
        lda (P2)
        cmp W
        txa
        eor #$FF
        adc (P2),y
        bcc noix
        lda P1
        adc #3
        sta P1
        bcc @j
        inc P1+1
@j:     lda W
        jmp (P1)

; what was put on the 65C02's stack (high half first) and AX
addhw:  ply
        sty P1
        ply
        sty P1+1
        stx R+1
        clc
        sta R
        pla
        adc R
        tay
        pla
        adc R+1
        tax
        tya
        inc P1
        beq @a
        jmp (P1)
@a:     inc P1+1
        jmp (P1)

; jsr range   .word lowest   .word highest        is AX between them?
range:  ply
        sty P1
        ply
        sty P1+1
        sta W
        stx W+1
        ldy #1
        sec
        sbc (P1),y
        iny
        txa
        sbc (P1),y
        bvc @a
        eor #$80
@a:     bmi @bad
        iny
        sec
        lda (P1),y
        sbc W
        iny
        lda (P1),y
        sbc W+1
        bvc @b
        eor #$80
@b:     bmi @bad
        lda P1
        clc
        adc #5
        sta P1
        bcc @j
        inc P1+1
@j:     lda W
        ldx W+1
        jmp (P1)
@bad:   lda P1+1
        pha
        lda P1
        pha
        lda #$91
        jmp rterror

; ---- whole numbers of four bytes: long.s has the rest ----
lld:    sta P1                          ; from AX to LH
        stx P1+1
        ldy #3
@a:     lda (P1),y
        sta LH,y
        dey
        bpl @a
        rts
lst:    sta P1                          ; and to AX
        stx P1+1
        ldy #3
@a:     lda LH,y
        sta (P1),y
        dey
        bpl @a
        rts
lpush:  ldy #3                          ; onto the stack
@a:     lda LH,y
        sta (SP),y
        dey
        bpl @a
lgrow:  clc
        lda SP
        adc #4
        sta SP
        bcc @b
        inc SP+1
@b:     rts
i2lpush: cpx #$80                       ; the same for AX, below zero or not;  the one in hand stays
        .byte $24                       ; (over the next one)
u2lpush: clc
        sta (SP)
        ldy #1
        txa
        sta (SP),y
        jsr lsign
        iny
        sta (SP),y
        iny
        sta (SP),y
        bra lgrow
lsign:  lda #0
        bcc @a
        dec a
@a:     rts
i2l:    cpx #$80                        ; AX to LH
        .byte $24
u2l:    clc
        sta LH
        stx LH+1
        jsr lsign
        sta LH+2
        sta LH+3
        rts
lbin:   sty @f+1                        ; the left one from the stack to LA, and to far, Y;  X stays
        sec
        lda SP
        sbc #4
        sta SP
        bcs @a
        dec SP+1
@a:     ldy #3
@b:     lda (SP),y
        sta LA,y
        dey
        bpl @b
@f:     ldy #0
        jmp far
qdiv:   ldy #L_QDIV8
        jmp far
qmul:   sta MULA                        ; AX * R, both Q8.8
        stx MULA+1
        ldy R
        sty MULB
        ldy R+1
        sty MULB+1
        tay
        lda PROD+2                      ; what a number below zero does to the third byte
        cpx #$80
        bcc @a
        sbc R
@a:     sty W
        bit R+1
        bpl @b
        sec
        sbc W
@b:     tax
        lda PROD+1
        rts

swapr:  ldy R                           ; AX and R change places
        sta R
        lda R+1
        stx R+1
        tax
        tya
        rts

; ---- parameters, and the counting of for ----
push1:  sta (SP)
        inc SP
        bne @a
        inc SP+1
@a:     rts
push2:  sta (SP)
        ldy #1
        txa
        sta (SP),y
        clc
        lda SP
        adc #2
        sta SP
        bcc @a
        inc SP+1
@a:     rts
forup:  sta L                           ; from AX to R: carry: at least once;  R: how often after that
        stx L+1
        sec
        lda R
        sbc L
        sta R
        lda R+1
        sbc L+1
        bra forend
fordown: sta L
        stx L+1
        sec
        sbc R
        sta R
        txa
        sbc R+1
forend: sta R+1
        bvc @a
        eor #$80
@a:     asl
        lda L
        ldx L+1
        bcs @no
        sec
        rts
@no:    clc
        rts
uforup: sta L                           ; the same for numbers from 0 to 65535
        stx L+1
        sec
        lda R
        sbc L
        sta R
        lda R+1
        sbc L+1
        bra ufend
ufordown: sta L
        stx L+1
        sec
        sbc R
        sta R
        txa
        sbc R+1
ufend:  sta R+1
        lda L
        ldx L+1
        rts
locadr: clc                             ; P2 := AY behind what the DISP entry X says;  keeps what was in L and R
        adc 0,x
        sta P2
        tya
        adc 1,x
        sta P2+1
        rts
put2:   ldy #1                          ; L, where forup left the first number, to P2
        lda L+1
        sta (P2),y
put1:   lda L
        sta (P2)
        rts
putr:   ldy #1
        lda R+1
        sta (P2),y
        lda R
        sta (P2)
        rts
count:  ldy #1                          ; Z: that was the last one;  else one less
        lda (P2)
        ora (P2),y
        beq @a
        jsr dec2
        lda #1
@a:     rts
inc2:   ldy #1
        clc
        lda (P2)
        adc #1
        sta (P2)
        lda (P2),y
        adc #0
        sta (P2),y
        rts
dec2:   ldy #1
        sec
        lda (P2)
        sbc #1
        sta (P2)
        lda (P2),y
        sbc #0
        sta (P2),y
        rts
inc1:   lda (P2)
        inc a
        sta (P2)
        rts
dec1:   lda (P2)
        dec a
        sta (P2)
        rts

; ---- memory ----
fillchar: ldx L                         ; from R, L bytes, all A
        beq @hi
        ldy #0
@a:     sta (R),y
        iny
        dex
        bne @a
        pha
        tya
        clc
        adc R
        sta R
        bcc @b
        inc R+1
@b:     pla
@hi:    ldx L+1
        beq @done
        ldy #0
@c:     sta (R),y
        iny
        bne @c
        inc R+1
        dex
        bne @c
@done:  rts

pushval: ldy R                          ; R bytes from AX onto the stack
        sty L
        ldy R+1
        sty L+1
        ldy SP
        sty R
        ldy SP+1
        sty R+1
        pha
        clc
        lda SP
        adc L
        sta SP
        lda SP+1
        adc L+1
        sta SP+1
        bcs @full
        adc #2
        bcs @full
        cmp HEAP+1
        bcs @full
        pla
        bra copy
@full:  lda #$FF
        jmp rterror

copy:   sta P1                          ; from AX to R, L bytes, upwards
        stx P1+1
        ldy #0
        ldx L+1
        beq @rest
@a:     lda (P1),y
        sta (R),y
        iny
        bne @a
        inc P1+1
        inc R+1
        dex
        bne @a
@rest:  ldx L
        beq @done
@b:     lda (P1),y
        sta (R),y
        iny
        dex
        bne @b
@done:  rts

move:   ldy L                           ; from R to L, AX bytes; they may lie over each other
        sty W
        ldy L+1
        sty W+1
        sta L
        stx L+1
        lda R
        cmp W
        lda R+1
        sbc W+1
        bcs @up
        clc                             ; downwards, from the end
        lda R+1
        adc L+1
        sta R+1
        clc
        lda W+1
        adc L+1
        sta W+1
        ldy L
        beq @pages
@a:     dey
        lda (R),y
        sta (W),y
        tya
        bne @a
@pages: ldx L+1
        beq @done
@p:     dec R+1
        dec W+1
        ldy #0
@b:     dey
        lda (R),y
        sta (W),y
        tya
        bne @b
        dex
        bne @p
@done:  rts
@up:    lda R
        ldx R+1
        ldy W
        sty R
        ldy W+1
        sty R+1
        bra copy

round4: clc
        adc #3
        bcc @a
        inx
@a:     and #$FC
        bne @b
        cpx #0
        bne @b
        lda #4
@b:     rts

new:    jsr round4                      ; AX bytes of the heap: their address
        sta L
        stx L+1
        lda #<FREE                      ; first what was given back:  link, size
        sta P2
        lda #>FREE
        sta P2+1
@look:  lda (P2)
        sta P1
        ldy #1
        lda (P2),y
        sta P1+1
        ora P1
        beq @fresh
        ldy #2
        lda (P1),y
        cmp L
        iny
        lda (P1),y
        sbc L+1
        bcs @fits
        lda P1
        sta P2
        lda P1+1
        sta P2+1
        bra @look
@fits:  dey
        sec                             ; the end of it, or all
        lda (P1),y
        sbc L
        sta W
        iny
        lda (P1),y
        sbc L+1
        sta W+1
        ora W
        beq @all
        lda W+1
        sta (P1),y
        dey
        lda W
        sta (P1),y
        clc
        adc P1
        pha
        lda W+1
        adc P1+1
        tax
        pla
        rts
@all:   lda (P1)
        sta (P2)
        ldy #1
        lda (P1),y
        sta (P2),y
        lda P1
        ldx P1+1
        rts
@fresh: sec
        lda HEAP
        sbc L
        sta W
        lda HEAP+1
        sbc L+1
        sta W+1
        bcc @full
        clc
        lda SP+1
        adc #2
        cmp W+1
        bcs @full
        lda W
        sta HEAP
        ldx W+1
        stx HEAP+1
        rts
@full:  lda #$FF
        jmp rterror

dispose: sta P1                         ; R bytes at AX
        stx P1+1
        lda R
        ldx R+1
        jsr round4
        ldy #2
        sta (P1),y
        iny
        txa
        sta (P1),y
        lda FREE
        sta (P1)
        ldy #1
        lda FREE+1
        sta (P1),y
        lda P1
        sta FREE
        lda P1+1
        sta FREE+1
        rts

mark:   lda HEAP
        ldx HEAP+1
        rts
release: sta HEAP
        stx HEAP+1
        stz FREE
        stz FREE+1
        rts
memavail: sec
        lda HEAP
        sbc SP
        pha
        lda HEAP+1
        sbc SP+1
        tax
        pla
        rts

; ---- chance ----
step:   lda SEED                        ; seed := seed * $660D + $3C6F, 32 bits
        sta MULA
        lda SEED+1
        sta MULA+1
        lda #$0D
        sta MULB
        lda #$66
        sta MULB+1
        clc
        lda PROD
        adc #$6F
        sta SEED
        lda PROD+1
        adc #$3C
        sta SEED+1
        lda PROD+2
        adc #0
        sta W
        lda PROD+3
        adc #0
        sta W+1
        lda SEED+2
        sta MULA
        lda SEED+3
        sta MULA+1
        clc
        lda PROD
        adc W
        sta SEED+2
        lda PROD+1
        adc W+1
        sta SEED+3
        rts
random: sta R                           ; from 0 to AX - 1
        stx R+1
        jsr step
        lda SEED+2
        sta MULA
        lda SEED+3
        sta MULA+1
        lda R
        sta MULB
        lda R+1
        sta MULB+1
        lda PROD+2
        ldx PROD+3
        rts
randomize: jsr p_time
        eor SEED+1
        sta SEED+1
        txa
        eor SEED+2
        sta SEED+2
        jmp step
copy_flat: lda 0                        ; for "xfer" in heap.s: W bytes from HS to HD with addresses of 24 bits.  Y is 0, and no interrupt may come
        ora #8
        sta 0
@l:     .byte $B7,$74                   ; lda [HS],y
        .byte $97,$77                   ; sta [HD],y
        iny
        cpy W
        bne @l
        lda 0
        and #$F7
        sta 0
        rts
