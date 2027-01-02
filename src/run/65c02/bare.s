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

; ---- what multiplies and divides, as in core.s.  But a program may have memory of its own where the registers are: {$DATA $C000,...}.  Then they are seen only while
; they are needed ----
PAGE    = $68
mul:
        ldy $01                         ; the registers may be hidden, behind a program's own memory
        sty PAGE
        stz $01
        sta MULA                        ; AX * R
        stx MULA+1
        lda R
        sta MULB
        lda R+1
        sta MULB+1
        lda PROD
        ldx PROD+1
        ldy PAGE
        sty $01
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
@b:
        ldy $01                         ; the registers may be hidden, behind a program's own memory
        sty PAGE
        stz $01
        lda R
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
        ldy PAGE
        sty $01
        rts
umod:   jsr udivide
        lda REST
        ldx REST+1
        ldy PAGE
        sty $01
        rts
udivide: tay
        lda R
        ora R+1
        beq @zero
        lda $01
        sta PAGE
        stz $01
        sty DIVN
        stx DIVN+1
        lda R
        sta DIVD
        lda R+1
        sta DIVD+1
        rts
@zero:  lda #$02
        jmp rterror
div:    jsr divide
        lda QUOT
        ldx QUOT+1
        ldy PAGE
        sty $01
        bit W
        bmi negate
        rts
mod:    jsr divide
        lda REST
        ldx REST+1
        ldy PAGE
        sty $01
        bit W+1
        bmi negate
        rts
index:  ply
        sty P1
        ply
        sty P1+1
        jsr times
        lda PROD
        ldx PROD+1
        ldy PAGE
        sty $01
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
        ldy PAGE
        sty $01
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
        lda $01
        sta PAGE
        stz $01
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

