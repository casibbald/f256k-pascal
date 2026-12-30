; session.s: Pascal for a program that has the K2's memory itself, which is Forge's editor.
;
; It lies in block 44, seen at $A000, beside the words that the compiler knows.  Whoever calls has $2000 to $9FFF in blocks 1 to 4, puts block 44 to
; $A000, calls s_compile or s_run, and puts back what was there.  The program's text is in block 32 on, with a 0 at its end.  The call takes the place of
; $0200 to $1FFF by the run-time for as long as it lasts; that and the zero page are again as they were when it comes back.  See docs/EDITOR.md.
        .org $AE00
s_compile: jmp compile                  ; $AE00
s_run:  jmp run                         ; $AE03
what:   .byte 0                         ; $AE06  0: well;  1: a mistake;  2: it was stopped;  3: something went wrong while it ran
number: .byte 0                         ; $AE07  the number of the mistake
line:   .word 0                         ; $AE08  where, both from 1
column: .byte 0                         ; $AE0A
says:   .word 0                         ; $AE0B  what is wrong, in words, a 0 behind them; a block's place at $A000
row:    .byte 0                         ; $AE0D  the row of the program's window (0 to 26) where it wrote last
lists:  .word 0,0                       ; $AE0E  the sentences: for mistakes, and for what goes wrong; tools/pack_session.py
SLOT1   = $09
SLOT2   = $0A
SESSION = 44                    ; blocks: this one,
LOW     = 45                    ; the run-time up to $1FFF,
KEPT    = 47                    ; and what the caller had there
TAIL    = $A800                 ; the rest of the run-time, six pages, for $2000 to $25FF of a program that runs

P_STOP  = K_PAR+8
P_ERROR = K_PAR+10
P_LINE  = K_PAR+11
P_COLUMN = K_PAR+13
P_FOUND = K_PAR+14
P_MAIN  = K_PAR+16

; pages from A to Y, X of them
pages:  sta @from+2
        sty @to+2
        ldy #0
@from:  lda $0000,y
@to:    sta $0000,y
        iny
        bne @from
        inc @from+2
        inc @to+2
        dex
        bne @from
        rts
swap_in: lda $F0
        sta kernel
        lda $F1
        sta kernel+1
        lda #KEPT
        sta SLOT1
        lda #LOW
        sta SLOT2
        lda #$02
        ldy #$22
        ldx #30
        jsr pages
        lda #$42
        ldy #$02
        ldx #30
        jsr pages
        lda #RUNS_IN
        sta SLOT1
        lda #>TAIL
        ldy #$20
        ldx #6
        jsr pages
        ldx #1
        stx SLOT1
        inx
        stx SLOT2
        lda #SESSION
        sta K_HOME
        stz P_STOP
        stz P_STOP+1
        stz what
        rts
swap_out: lda #KEPT
        sta SLOT1
        lda #$22
        ldy #$02
        ldx #30
        jsr pages
        lda #1
        sta SLOT1
        lda kernel
        sta $F0
        lda kernel+1
        sta $F1
        rts

compile: jsr swap_in
        jsr K_COMPILE
        ldx #5
@a:     lda P_MAIN,x
        sta program,x
        dex
        bpl @a
        lda P_ERROR
        beq swap_out
        ldx P_LINE
        ldy P_LINE+1
        stx line
        sty line+1
        ldx P_COLUMN
        stx column
        ldx #1
        ldy #0
        bra told

run:    jsr swap_in
        ldx #1
@a:     lda program,x
        sta MAIN,x
        lda program+2,x
        sta CODEEND,x
        lda program+4,x
        sta DATA,x
        dex
        bpl @a
        stz TOP
        lda #$C0
        sta TOP+1
        stz K_COLUMN
        stz K_ROW
        jsr K_RUN
        lda K_ROW
        sta row
        lda ERROR_CODE
        beq swap_out                    ; it ended
        cmp #$C0
        bne @b
        lda #2                          ; it was stopped
        sta what
        bra swap_out
@b:     ldx ERROR_IO
        beq @c
        lda #1
@c:     pha
        lda ERROR_AT                    ; in which line?  Compile it again, up to there.
        sta P_STOP
        lda ERROR_AT+1
        sta P_STOP+1
        jsr K_COMPILE
        lda P_FOUND
        sta line
        lda P_FOUND+1
        sta line+1
        lda #1
        sta column
        pla
        ldx #3
        ldy #2
; A: the number;  X: what it is;  Y: its list of sentences
told:   sta number
        stx what
        lda lists,y
        sta @s+1
        lda lists+1,y
        sta @s+2
@next:  jsr @s                          ; the number of a sentence, 0 for the last one, which is for all others
        beq @is
        cmp number
        beq @is
@skip:  jsr @s
        bne @skip
        bra @next
@is:    lda @s+1
        sta says
        lda @s+2
        sta says+1
        jmp swap_out
@s:     lda $FFFF
        inc @s+1
        bne @r
        inc @s+2
@r:     cmp #0
        rts
kernel: .word 0
program: .word 0,0,0
