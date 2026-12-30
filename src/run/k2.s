; k2.s: the K2 itself: screen, keys, clock; and the way between the parts of the program.
;
; Everything here lies below $2000, in block 0, which always stays in its place.  What is at $2000 to $BFFF changes:
;     the shell            blocks 1 to 5           files, messages
;     the compiler         blocks 40 to 43, and 46 for the names
;     a program running    blocks 11 to 15         the end of the run-time, then the program itself
; The tests replace the routines p_... by their own.
        .export p_putc,p_getkey,p_keyhit,p_poll,p_exit,p_time,p_delay,p_clrscr,p_gotoxy,p_clreol
        .export k_run,k_compile,k_real,k_par,k_event,STRBUF,k_column,k_row,k_home,RUNS_IN

IOPAGE  = $01                   ; what is at $C000: 0 chips, 2 letters, 3 their colours
SLOT1   = $09
SLOT5   = $0D
NEXT    = $FF00                 ; the kernel's calls
YIELD   = $FF0C
TIMER   = $FFF0
CURSOR  = $D010

RUNS_IN = 11                    ; blocks, as in src/k2/share.h
COMPILER = 40
NAMES   = 46

LEFT    = 2                     ; the window for the program: not to the edges, which a television hides
ABOVE   = 1
COLS    = 76
ROWS    = 27

k_par:  .res 24                 ; what shell and compiler tell each other: src/k2/share.h
k_event: .res 8                 ; the kernel's answers
k_column: .byte 0
k_row:  .byte 0
k_home: .byte 5                 ; what is at $A000 in the part that called
keys:   .res 16                 ; typed, not yet read
key_in: .byte 0
key_out: .byte 0
safe:   .res 224                ; the zero page of who called, from $10
safe1:  .res 256                ; and its stack
safesp: .byte 0
KP      = $64                   ; (zero page, for the screen only)
KP2     = $66

; ---- from one part to another ----
k_compile: lda #<$2000
        sta k_go+1
        lda #>$2000
        sta k_go+2
        ldx #COMPILER
        ldy #NAMES
        bra k_leave
k_run:  lda #<run
        sta k_go+1
        lda #>run
        sta k_go+2
        lda #<k_event
        sta $F0
        lda #>k_event
        sta $F1
        stz key_in
        stz key_out
        ldx #RUNS_IN
        ldy #RUNS_IN+4
k_leave: phx
        ldx #0
@a:     lda $10,x
        sta safe,x
        inx
        cpx #224
        bne @a
        plx
        jsr k_map
        tsx
        stx safesp
        ldx #0
@b:     lda $0100,x
        sta safe1,x
        inx
        bne @b
        ldx #$FF                        ; all of the stack is there for it
        txs
k_go:   jmp $2000
p_exit:                         ; and back; whoever ends jumps here
        ldx #0
@b:     lda safe1,x
        sta $0100,x
        inx
        bne @b
        ldx safesp
        txs
        ldx #1
        ldy k_home
        jsr k_map
        ldx #0
@a:     lda safe,x
        sta $10,x
        inx
        cpx #224
        bne @a
        stz IOPAGE
        rts
k_map:  sty SLOT5               ; X: the block for $2000, and the three after it;  Y: that for $A000
        stx SLOT1
        inx
        stx SLOT1+1
        inx
        stx SLOT1+2
        inx
        stx SLOT1+3
        rts

; for the compiler: the text in STRBUF as a real, to T..T+5 of k_real_to;  A = 0: it is one
k_real: ldx #0
@a:     lda $10,x
        sta safe2,x
        inx
        cpx #$56
        bne @a
        lda SLOT1
        pha
        lda #RUNS_IN
        sta SLOT1
        lda #<STRBUF
        sta P3
        lda #>STRBUF
        sta P3+1
        jsr toreal
        sta k_par
        lda #<k_par+1
        ldx #>k_par
        jsr fst
        pla
        sta SLOT1
        ldx #0
@b:     lda safe2,x
        sta $10,x
        inx
        cpx #$56
        bne @b
        rts
safe2:  .res $56

; ---- the screen: 80 x 30 letters, of which the program has a window ----
where:  ldx k_row                       ; KP: the place of the next letter
        lda @low,x
        clc
        adc k_column
        sta KP
        lda @high,x
        adc #0
        sta KP+1
        rts
@low:   .byte <($C052+0*80),<($C052+1*80),<($C052+2*80),<($C052+3*80),<($C052+4*80),<($C052+5*80),<($C052+6*80),<($C052+7*80),<($C052+8*80)
        .byte <($C052+9*80),<($C052+10*80),<($C052+11*80),<($C052+12*80),<($C052+13*80),<($C052+14*80),<($C052+15*80),<($C052+16*80),<($C052+17*80)
        .byte <($C052+18*80),<($C052+19*80),<($C052+20*80),<($C052+21*80),<($C052+22*80),<($C052+23*80),<($C052+24*80),<($C052+25*80),<($C052+26*80)
@high:  .byte >($C052+0*80),>($C052+1*80),>($C052+2*80),>($C052+3*80),>($C052+4*80),>($C052+5*80),>($C052+6*80),>($C052+7*80),>($C052+8*80)
        .byte >($C052+9*80),>($C052+10*80),>($C052+11*80),>($C052+12*80),>($C052+13*80),>($C052+14*80),>($C052+15*80),>($C052+16*80),>($C052+17*80)
        .byte >($C052+18*80),>($C052+19*80),>($C052+20*80),>($C052+21*80),>($C052+22*80),>($C052+23*80),>($C052+24*80),>($C052+25*80),>($C052+26*80)

p_putc: cmp #32
        bcc @sign
        pha
        lda k_column                    ; the line is full: go on in the next
        cmp #COLS
        bcc @a
        stz k_column
        jsr @down
@a:     jsr where
        pla
        ldx #2
        stx IOPAGE
        sta (KP)
        stz IOPAGE
        inc k_column
        rts
@sign:  cmp #13
        bne @b
        stz k_column
        rts
@b:     cmp #10
        beq @down
        cmp #8
        bne @c
        lda k_column
        beq @r
        dec k_column
@r:     rts
@c:     cmp #12
        beq p_clrscr
        rts
@down:  lda k_row
        cmp #ROWS-1
        bcs @scroll
        inc k_row
        rts
@scroll: lda #<$C052
        sta KP
        lda #>$C052
        sta KP+1
        lda #<($C052+80)
        sta KP2
        lda #>($C052+80)
        sta KP2+1
        lda #2
        sta IOPAGE
        ldx #ROWS-1
@s1:    ldy #COLS-1
@s2:    lda (KP2),y
        sta (KP),y
        dey
        bpl @s2
        lda KP2
        sta KP
        ldy KP2+1
        sty KP+1
        clc
        adc #80
        sta KP2
        bcc @s3
        inc KP2+1
@s3:    dex
        bne @s1
        bra blank
; one line of spaces at KP, from Y down
blank:  ldy #COLS-1
        lda #2
        sta IOPAGE
        lda #' '
@a:     sta (KP),y
        dey
        bpl @a
        stz IOPAGE
        rts
p_clrscr: stz k_column
        lda #ROWS-1
        sta k_row
@a:     jsr where
        jsr blank
        dec k_row
        bpl @a
        stz k_row
        rts
p_clreol: jsr where
        lda #2
        sta IOPAGE
        ldy k_column
@a:     cpy #COLS
        bcs @r
        lda #' '
        sta (KP)
        inc KP
        bne @b
        inc KP+1
@b:     iny
        bra @a
@r:     stz IOPAGE
        rts
p_gotoxy: ldx R                         ; column R, line A, from 1
        beq @a
        dex
        cpx #COLS
        bcc @a
        ldx #COLS-1
@a:     stx k_column
        tax
        beq @b
        dex
        cpx #ROWS
        bcc @b
        ldx #ROWS-1
@b:     stx k_row
        rts

; ---- the keys ----
p_poll: stz k_event                     ; everything that waits
        jsr NEXT
        bcs @r
        lda k_event
        cmp #8                          ; a key went down
        bne p_poll
        lda k_event+5
        beq p_poll
        cmp #3
        beq @stop
        cmp #27
        beq @stop
        ldx k_event+6                   ; F1 and the like: no letters
        bmi p_poll
        ldx key_in
        sta keys,x
        inx
        txa
        and #15
        cmp key_out
        beq p_poll                      ; full
        sta key_in
        bra p_poll
@stop:  lda #$80
        sta STOPPED
@r:     rts
p_keyhit: jsr p_poll
        bit STOPPED
        bmi @stop
        ldx #0
        lda key_in
        cmp key_out
        beq @no
        lda #1
        rts
@no:    txa
        rts
@stop:  jmp stop
p_getkey: jsr cursor
@a:     jsr p_poll
        bit STOPPED
        bmi @stop
        ldx key_out
        cpx key_in
        bne @is
        jsr YIELD
        bra @a
@is:    stz CURSOR
        lda keys,x
        pha
        inx
        txa
        and #15
        sta key_out
        pla
        rts
@stop:  stz CURSOR
        jmp stop
cursor: lda k_column
        cmp #COLS
        bcc @a
        lda #COLS-1
@a:     clc
        adc #LEFT
        sta CURSOR+4
        stz CURSOR+5
        lda k_row
        clc
        adc #ABOVE
        sta CURSOR+6
        stz CURSOR+7
        lda #'_'
        sta CURSOR+2
        lda #1                          ; it blinks
        sta CURSOR
        rts

; ---- the clock ----
frames: lda #$80                        ; A: sixtieths of a second, going round
        sta $F3
        jmp TIMER
p_time: lda #$81
        sta $F3
        jsr TIMER
        pha
        jsr frames
        plx
        rts
p_delay: sta DIVN                       ; AX thousandths of a second
        stx DIVN+1
        lda #17
        sta DIVD
        stz DIVD+1
        lda QUOT
        sta W
        lda QUOT+1
        sta W+1
@next:  lda W
        ora W+1
        beq @r
        jsr frames
        sta W2
@wait:  jsr YIELD
        jsr p_poll
        bit STOPPED
        bmi @stop
        jsr frames
        cmp W2
        beq @wait
        lda W
        bne @d
        dec W+1
@d:     dec W
        bra @next
@r:     rts
@stop:  jmp stop
