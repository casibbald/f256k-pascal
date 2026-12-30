; k2.s: the K2 itself: screen, keys, clock; and the way between the parts of the program.
;
; Everything here lies below $2000, in block 0, which always stays in its place.  What is at $2000 to $BFFF changes:
;     the shell            blocks 1 to 5           files, messages
;     the compiler         blocks 40 to 43, and 46 for the names
;     a program running    blocks 11 to 15
;     far.s                block 55                at $2000, while the program calls something in it
; The tests replace the routines p_... by their own.
        .export p_putc,p_getkey,p_keyhit,p_poll,p_exit,p_time,p_delay,p_clrscr,p_gotoxy,p_clreol,p_start,G_BLOCK,p_insline,p_delline
        .export low_end,far_end,FARS,k_run,k_compile,k_real,k_include,k_par,k_event,STRBUF,k_column,k_row,k_home,RUNS_IN,F_SAVE

IOPAGE  = $01                   ; what is at $C000: 0 chips, 2 letters, 3 their colours
SLOT1   = $09
SLOT5   = $0D
NEXT    = $FF00                 ; the kernel's calls
YIELD   = $FF0C
TIMER   = $FFF0
CURSOR  = $D010

RUNS_IN = 11                    ; blocks, as in src/k2/share.h
FARS    = 55
G_BLOCK = 54                    ; its upper half: gfx.s
COMPILER = 40
NAMES   = 46

LEFT    = 2                     ; the whole window for a program: not to the edges, which a television hides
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
safesp: .byte 0
wleft:  .byte LEFT              ; the window now
wtop:   .byte ABOVE
wcols:  .byte COLS
wrows:  .byte ROWS
wlast:  .byte ROWS-1            ; its last line
attr:   .byte $F0               ; the letters' colour * 16 + that of the ground
HELD_N  = 6
held:   .res HELD_N             ; keys that are down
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
        phy
        lda #FARS                       ; what the caller has in the zero page, from $10, and on its stack
        sta SLOT1
        ldx #0
@a:     lda $00,x
        sta SAFE,x
        lda $0100,x
        sta SAFE1,x
        inx
        bne @a
        ply
        plx
        jsr k_map
        tsx
        stx safesp
        ldx #$FF                        ; all of the stack is there for it
        txs
k_go:   jmp $2000
p_exit:                         ; and back; whoever ends jumps here
        lda #FARS
        sta SLOT1
        ldx #0
@b:     lda SAFE1,x
        sta $0100,x
        inx
        bne @b
        ldx safesp
        txs
        ldx #$10
@a:     lda SAFE,x
        sta $00,x
        inx
        cpx #$F0
        bne @a
        ldx #1
        ldy k_home
        jsr k_map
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

; for the compiler: farfiles.s says what
k_real: ldy #F_KREAL
        jmp far
k_include: ldy #F_INCLUDE
        jmp far

; ---- the screen: 80 x 30 letters, of which the program has a window ----
where:  clc                             ; KP: the place of the next letter
        lda k_row
        adc wtop
        sta KP
        asl                             ; * 80
        asl
        adc KP
        stz KP+1
        asl
        rol KP+1
        asl
        rol KP+1
        asl
        rol KP+1
        asl
        rol KP+1
        adc wleft
        bcc @a
        inc KP+1
        clc
@a:     adc k_column
        sta KP
        lda KP+1
        adc #$C0
        sta KP+1
        rts

p_putc: cmp #32
        bcc @sign
        pha
        lda k_column                    ; the line is full: go on in the next
        cmp wcols
        bcc @a
        stz k_column
        jsr @down
@a:     jsr where
        pla
        ldx #2
        stx IOPAGE
        sta (KP)
        inc IOPAGE                      ; 3: the colours
        lda attr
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
        cmp wlast
        bcs @scroll
        inc k_row
        rts
@scroll: lda k_column                   ; every line gets what is in the next one
        pha
        stz k_column
        stz k_row
@s1:    lda k_row
        cmp wlast
        beq @s2
        jsr where
        lda KP
        sta KP2
        lda KP+1
        sta KP2+1
        inc k_row
        jsr where
        jsr copyline
        bra @s1
@s2:    jsr where
        jsr blank
        pla
        sta k_column
        rts
copyline: ldx #2                        ; the line at KP to KP2, letters and colours
@p:     stx IOPAGE
        ldy wcols
@a:     dey
        lda (KP),y
        sta (KP2),y
        cpy #0
        bne @a
        inx
        cpx #4
        bne @p
        stz IOPAGE
        rts
blank:  lda wcols                       ; spaces from KP on, A of them
blanka: tay
        beq @r
        ldx #2
        stx IOPAGE
        phy
        lda #' '
@a:     dey
        sta (KP),y
        bne @a
        inx
        stx IOPAGE
        ply
        lda attr
@b:     dey
        sta (KP),y
        bne @b
        stz IOPAGE
@r:     rts
p_clrscr: stz k_column
        lda wlast
        sta k_row
@a:     jsr where
        jsr blank
        dec k_row
        bpl @a
        stz k_row
        rts
p_clreol: jsr where
        sec
        lda wcols
        sbc k_column
        beq @r
        bcs blanka
@r:     rts
p_gotoxy: ldx R                         ; column R, line A, from 1
        beq @a
        dex
        cpx wcols
        bcc @a
        ldx wcols
        dex
@a:     stx k_column
        tax
        beq @b
        dex
        cpx wrows
        bcc @b
        ldx wlast
@b:     stx k_row
        rts

; the lines from this one on move: down, or up over this one
p_insline: jsr line0
        lda wlast
        sta k_row
@a:     lda k_row
        cmp W2
        beq lineend
        jsr where                       ; from the line above
        lda KP
        sta KP2
        lda KP+1
        sta KP2+1
        dec k_row
        jsr where
        jsr copyline
        bra @a
line0:  lda k_row
        sta W2
        ldy k_column
        sty W
        stz k_column
        rts
lineend: jsr where
        jsr blank
        lda W
        sta k_column
        lda W2
        sta k_row
        rts
p_delline: jsr line0
@b:     lda k_row
        cmp wlast
        beq lineend
        jsr where
        lda KP
        sta KP2
        lda KP+1
        sta KP2+1
        inc k_row
        jsr where
        jsr copyline
        bra @b

; ---- the keys ----
p_poll: stz k_event                     ; everything that waits
        jsr NEXT
        bcs @none
        jsr p_event
        bra p_poll
@none:  rts
p_event: lda k_event                    ; what the kernel told: a key?
        cmp #10                         ; one is up again
        bne @d
        lda k_event+5
        ldx #HELD_N-1
@u:     cmp held,x
        bne @v
        stz held,x
@v:     dex
        bpl @u
        rts
@d:     cmp #8                          ; one went down
        bne @r
        lda k_event+5
        beq @r
        ldx #HELD_N-1
@w:     ldy held,x
        beq @h
        dex
        bne @w
@h:     sta held,x
        cmp #3
        beq @stop
        cmp #27
        beq @stop
        ldx k_event+6                   ; F1 and the like: no letters
        bmi @r
        ldx key_in
        sta keys,x
        inx
        txa
        and #15
        cmp key_out
        beq @r                          ; full
        sta key_in
        rts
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
        cmp wcols
        bcc @a
        lda wcols
        dec a
@a:     clc
        adc wleft
        sta CURSOR+4
        stz CURSOR+5
        lda k_row
        clc
        adc wtop
        sta CURSOR+6
        stz CURSOR+7
        lda #'_'
        sta CURSOR+2
        lda #1                          ; it blinks
        sta CURSOR
        rts

p_start: ldy #F_SCREEN                   ; a program begins: a clean screen
        jmp far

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
