; session.s: Pascal for a program that has the K2's memory itself, which is Forge's editor.
;
; It lies in block 44, seen at $A000, beside the words that the compiler knows.  Whoever calls has $2000 to $9FFF in blocks 1 to 4, puts block 44 to
; $A000, calls s_compile or s_run, and puts back what was there.  The program's text is in block 32 on, with a 0 at its end.  The call takes the place of
; $0200 to $1FFF by the run-time for as long as it lasts; that and the zero page are again as they were when it comes back.  See docs/EDITOR.md.
        .org $A700
s_compile: jmp compile                  ; $A700
s_run:  jmp run                         ; $A703
what:   .byte 0                         ; $A706  0: well;  1: a mistake;  2: it was stopped;  3: something went wrong while it ran
number: .byte 0                         ; $A707  the number of the mistake
line:   .word 0                         ; $A708  where, both from 1
column: .byte 0                         ; $A70A
says:   .word 0                         ; $A70B  what is wrong, in words, a 0 behind them; a block's place at $A000
row:    .byte 0                         ; $A70D  the row of the program's window (0 to 26) where it wrote last
lists:  .word 0,0,0                     ; $A70E  the sentences: for mistakes, for what goes wrong, and with files; tools/pack_session.py
folder: .res 66                         ; $A714  the caller's: where files are whose names have no / at the beginning. Its length, itself, a / at its end
tiles:  .byte 0                         ; $A756  not 0: after s_run, the program had something in blocks 16 to 31, where the caller's letters are;
                                        ;        after s_compile, there is code in them or in block 15
s_save: jmp keep                        ; $A757  puts what was compiled on the card as a program that starts by itself
given:  .res 66                         ; $A75A  under this path, its length first
SLOT1   = $09
SLOT2   = $0A
SESSION = 44                    ; blocks: this one,
LOW     = 45                    ; the run-time up to $1FFF,
KEPT    = 47                    ; and what the caller had there

P_STOP  = K_PAR+8
P_ERROR = K_PAR+10
P_LINE  = K_PAR+11
P_COLUMN = K_PAR+13
P_FOUND = K_PAR+14
P_MAIN  = K_PAR+16
P_END   = K_PAR+18
P_IN    = K_PAR+22
P_MODE  = K_PAR+24
P_STOPIN = K_PAR+27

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
        jsr set_folder
        jsr K_COMPILE
        ldx #5
@a:     lda P_MAIN,x
        sta program,x
        dex
        bpl @a
        ldx #2
@m:     lda P_MODE,x
        sta layout,x
        dex
        bpl @m
        lda layout                      ; did it write to block 15, or to 16 and on?
        ora layout+2
        ldx P_END+1
        cpx #$A0
        bcc @n
        lda #1
@n:     sta tiles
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

set_folder: lda SLOT1
        pha
        lda #FARS
        sta SLOT1
        ldx #65
@f:     lda folder,x
        sta FOLDER,x
        dex
        bpl @f
        pla
        sta SLOT1
        rts

variables: ldx #1
@a:     lda program,x
        sta MAIN,x
        lda program+2,x
        sta CODEEND,x
        lda program+4,x
        sta DATA,x
        dex
        bpl @a
        stz TOP
        lda layout+1
        sta FAR_LOW
        lda layout+2
        sta FAR_PIC
        lda #$C0
        ldx layout
        beq @t
        lda #$A0
@t:     sta TOP+1
        rts

run:    jsr swap_in
        jsr variables
        stz K_COLUMN
        stz K_ROW
        jsr K_RUN
        lda #FARS
        sta SLOT1
        lda TOUCHED
        sta tiles
        lda #1
        sta SLOT1
        lda K_ROW
        sta row
        lda ERROR_CODE
        beq swap_out                    ; it ended
        cmp #$C0
        bne @b
        lda #2                          ; it was stopped
        sta what
        bra swap_out
@b:     pha
        lda ERROR_AT                    ; in which line?  Compile it again, up to there.
        sta P_STOP
        lda ERROR_AT+1
        sta P_STOP+1
        lda ERROR_BLOCK
        sta P_STOPIN
        lda layout
        sta P_MODE
        jsr K_COMPILE
        lda P_FOUND
        sta line
        lda P_FOUND+1
        sta line+1
        lda #1
        sta column
        pla
        ldx #3
        ldy ERROR_IO
        beq @d
        ldy #2
@d:     iny
        iny
        jmp told
keep:   ldx #223                        ; (the other two are left by k_leave, which keeps the caller's zero page; this one works in it)
@a:     lda $10,x
        sta zero,x
        dex
        cpx #$FF
        bne @a
        jsr save
        ldx #223
@b:     lda zero,x
        sta $10,x
        dex
        cpx #$FF
        bne @b
        rts
save:   jsr swap_in
        jsr set_folder                  ; (it still finds its files there)
        jsr variables
        ldx #65
@a:     lda given,x
        sta STRBUF,x
        dex
        bpl @a
        ldy #F_SAVE
        jsr FAR
        lda IORES
        bne @b
        jmp swap_out
@b:     stz IORES
        ldy #1
        sty ERROR_IO
        stz P_IN
        stz P_IN+1
        ldx #3
        ldy #4
        bra told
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
        lda P_IN                        ; in a file that this line asks for: which one, and its line, come first
        ora P_IN+1
        beq @out
        ldx #0
        ldy #0
@name:  cpy STRBUF
        beq @num
        iny
        lda STRBUF,y
        sta talk,x
        inx
        cpx #24
        bne @name
@num:   lda #' '
        sta talk,x
        inx
        lda P_IN
        sta $DE06
        lda P_IN+1
        sta $DE07
        ldy #0
@d:     lda #10                         ; the K2 divides
        sta $DE04
        stz $DE05
        lda $DE16
        ora #'0'
        pha
        iny
        lda $DE14
        pha
        lda $DE15
        sta $DE07
        pla
        sta $DE06
        ora $DE07
        bne @d
@e:     pla
        sta talk,x
        inx
        dey
        bne @e
        lda #':'
        sta talk,x
        inx
        lda #' '
        sta talk,x
        inx
@rest:  jsr @s
        sta talk,x
        beq @said
        inx
        cpx #75
        bne @rest
        stz talk,x
@said:  lda #<talk
        sta says
        lda #>talk
        sta says+1
@out:   jmp swap_out
@s:     lda $FFFF
        inc @s+1
        bne @r
        inc @s+2
@r:     cmp #0
        rts
kernel: .word 0
zero:   .res 224
talk:   .res 76
program: .word 0,0,0
layout: .byte 0,0,0                     ; P_MODE, P_FARLOW and P_FARPIC
