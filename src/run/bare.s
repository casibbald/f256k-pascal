; The run-time of a program that has none ({$BARE}): what differs from the other files there.
;
; tools/make_bare.py cuts the routines that src/compiler/alone.c lists out of core.s and text.s, one piece each, and takes those below instead of the ones of the
; same name.  The compiler puts only the pieces that are called in front of the program.  What begins with S_ is filled in by the compiler.

begin:  sei                             ; (a nop, when the program puts no address into the vectors: alone.c)
        cld
        ldx #$FF
        txs
        lda @d                          ; the global variables begin as zeros
        sta P1
        lda @d+1
        sta P1+1
@clr:   lda P1
        cmp @d+2
        lda P1+1
        sbc @d+3
        bcs @go
        lda #0
        sta (P1)
        inc P1
        bne @clr
        inc P1+1
        bra @clr
@go:    jsr fresh
        jmp S_MAIN
@d:     .word S_DATA,S_TOP

fresh:  lda @s                          ; the stack for parameters and variables is empty
        sta SP
        lda @s+1
        sta SP+1
        lda @s+2
        sta HEAP
        lda @s+3
        sta HEAP+1
        rts
@s:     .word S_STACK,S_BEHIND

halt:   bra halt

nothing: rti                            ; for the vectors that the program does not want

; A mistake: number A.  The place is the last call that the program itself made: the 65C02's stack still knows it.
err90:  lda #$90
rterror: sta R
        tsx
@next:  inx
        cpx #$FF
        beq @none
        sec
        lda $0100,x
        sbc #2
        sta P1
        lda $0101,x
        sbc #0
        sta P1+1
        lda P1
        cmp @c
        lda P1+1
        sbc @c+1
        bcc @next
        lda P1
        cmp @c+2
        lda P1+1
        sbc @c+3
        bcs @next
        lda (P1)
        cmp #$20
        bne @next
        ldy #1                          ; and it calls one of these here
        lda (P1),y
        cmp @c
        iny
        lda (P1),y
        sbc @c+1
        bcs @next
        bra @tell
@none:  stz P1
        stz P1+1
@tell:  ldx #$FF
        txs
        jsr fresh
        lda R
        ldx #0
        jsr push2
        lda P1
        ldx P1+1
        jsr S_FAILED                    ; procedure failed(number, place: integer)
        jmp halt
@c:     .word S_USER,S_END

; as in core.s, but nobody asks for RUN/STOP, and the 65C02's stack is not put aside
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
        bcs @full
        lda P1
        adc #5
        tax
        lda P1+1
        adc #0
        pha
        phx
        jmp enterz
@full:  lda #$FF
        jmp rterror

enterz: clc
        lda SP+1
        bra entered
enterb: sta (SP)
        stx P1
        sty P1+1
        ldy #1
        lda BP
        sta (SP),y
        iny
        lda BP+1
        sta (SP),y
        bra enterc
enterw: sta P1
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
entered: adc #2
        cmp HEAP+1
        bcs @full
        tsx
        cpx #$20
        bcc @full
        rts
@full:  lda #$FF
        jmp rterror

lchr:   sty @c+1                        ; the letter Y as a string to compare: its address to R
        ldy @p
        sty R
        ldy @p+1
        sty R+1
        rts
@p:     .word @c
@c:     .byte 1,0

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
        bcc @bad
        lda P1
        adc #3
        sta P1
        bcc @j
        inc P1+1
@j:     lda W
        jmp (P1)
@bad:   lda P1+1
        pha
        lda P1
        pha
        jmp err90                       ; (a piece of its own, without the other ways to an index)
