; long.s: whole numbers of four bytes (longint, cardinal), and those with a fixed point: Q12.12 has four bytes too, counted in 4096ths, Q8.8 two, in 256ths.
;
; Seen at $3700 while it is called, by "far" in core.s, in the block L_BLOCK, whose beginning belongs to the compiler.  The one in hand is LH, where a real in
; hand is too; the left one, which "lbin" in core.s took from the stack, is LA.  Two bytes come and go in AX.  With Q12.12, X says what LA is still: 0 the
; same, 1 a whole number, 2 a Q8.8.
        .export L_BLOCK,long_end
        .export L_ADD,L_SUB,L_MUL,L_DIV,L_MOD,L_UDIV,L_UMOD,L_AND,L_OR,L_XOR,L_SHL,L_SHR,L_CMP,L_NEG,L_NOT,L_ABS,L_INC,L_DEC
        .export L_QADD,L_QSUB,L_QMUL,L_QDIV,L_QCMP,L_2F,L_U2F,L_Q2F,L_Q82F,L_F2L,L_F2LR,L_F2Q,L_F2Q8,L_Q8TOQ,L_QTOQ8,L_ITOQ,L_QTRUNC,L_QROUND
        .export L_WLONG,L_WULONG,L_WQ,L_PARSE,L_MIX

        .org $3700
nb:     .res 24                         ; ldigits, the last one first
sign:   .byte 0
sign2:  .byte 0
point:  .byte 0
exact:  .byte 0
extra:  .byte 0
        .res 9
        .word l_add,l_sub,l_mul,l_div,l_mod,l_udiv,l_umod,l_and,l_or,l_xor,l_shl,l_shr,l_cmp,l_neg,l_not,l_abs,l_inc,l_dec
        .word l_qadd,l_qsub,l_qmul,l_qdiv,l_qcmp,l_2f,l_u2f,l_q2f,l_q82f,l_f2l,l_f2lr,l_f2q,l_f2q8,l_q8toq,l_qtoq8,l_itoq,l_qtrunc,l_qround
        .word l_wlong,l_wulong,l_wq,l_parse,l_wintw,l_mix,l_qdiv8,l_insline,l_delline

; ---- one operation after the other ----
toq:  dex                             ; LA becomes a Q12.12
        bmi negr
        bne @four
        ldx #LA
        jsr up8
@four:     ldx #LA
up4:    ldy #4                          ; the four bytes at X, times 16
@a:     asl 0,x
        rol 1,x
        rol 2,x
        rol 3,x
        dey
        bne @a
@r:     rts
up8:    lda 2,x                         ; times 256
        sta 3,x
        lda 1,x
        sta 2,x
        lda 0,x
        sta 1,x
        stz 0,x
        rts
l_qadd: jsr toq
l_add:  clc
        ldx #0
        ldy #4
@a:     lda LA,x
        adc LH,x
        sta LH,x
        inx
        dey
        bne @a
        rts
l_qsub: jsr toq
l_sub:  sec
        ldx #0
        ldy #4
@a:     lda LA,x
        sbc LH,x
        sta LH,x
        inx
        dey
        bne @a
        rts
l_and:  ldx #3
@a:     lda LA,x
        and LH,x
        sta LH,x
        dex
        bpl @a
        rts
l_or:   ldx #3
@a:     lda LA,x
        ora LH,x
        sta LH,x
        dex
        bpl @a
        rts
l_xor:  ldx #3
@a:     lda LA,x
        eor LH,x
        sta LH,x
        dex
        bpl @a
        rts
l_not:  ldx #3
@a:     lda LH,x
        eor #$FF
        sta LH,x
        dex
        bpl @a
        rts
l_abs:  bit LH+3
        bpl negr
l_neg:  ldx #LH
neg:    sec                             ; the four bytes at X
        ldy #4
@a:     lda #0
        sbc 0,x
        sta 0,x
        inx
        dey
        bne @a
negr:   rts
l_inc:  ldx #LH
@a:     inc 0,x
        bne negr
        inx
        cpx #LH+4
        bne @a
        rts
l_dec:  ldx #0
        sec
        lda #0
        ldy #4
        clc
@a:     lda LH,x                        ; and -1 to it
        adc #$FF
        sta LH,x
        inx
        dey
        bne @a
        rts
lcount:  ldy LH                          ; how far to shift, 32 for all that is more;  LA becomes the one in hand
        lda LH+1
        ora LH+2
        ora LH+3
        bne @a
        cpy #33
        bcc @b
@a:     ldy #32
@b:     ldx #3
@c:     lda LA,x
        sta LH,x
        dex
        bpl @c
        tya
        rts
l_shl:  jsr lcount
        beq @r
@a:     asl LH
        rol LH+1
        rol LH+2
        rol LH+3
        dey
        bne @a
@r:     rts
l_shr:  jsr lcount
        beq @r
@a:     lsr LH+3
        ror LH+2
        ror LH+1
        ror LH
        dey
        bne @a
@r:     rts
l_qcmp: jsr toq
        ldx #0
l_cmp:  txa                             ; X: 1 for cardinals
        bne ucmp
        lda LA+3                        ; A: $FF, 0 or 1, as the left one is less, the same or greater
        eor #$80
        sta LA+3
        lda LH+3
        eor #$80
        sta LH+3
ucmp:   ldx #3
@a:     lda LA,x
        cmp LH,x
        bne @d
        dex
        bpl @a
        lda #0
        rts
@d:     lda #1
        bcs @r
        lda #$FF
@r:     rts

; ---- times ----
product: ldx #7                         ; T: LA * LH, eight bytes, without signs
@z:     stz T,x
        dex
        bpl @z
        ldx #0
        ldy #0
        jsr @part
        ldx #0
        jsr @plus
        lda LA+2
        ora LA+3
        beq @a
        ldx #2
        ldy #0
        jsr @part
        ldx #2
        jsr @plus
@a:     lda LH+2
        ora LH+3
        beq @r
        ldx #0
        ldy #2
        jsr @part
        ldx #2
        jsr @plus
        ldx #2
        ldy #2
        jsr @part
        ldx #4
@plus:  clc
        lda T,x
        adc PROD
        sta T,x
        lda T+1,x
        adc PROD+1
        sta T+1,x
        lda T+2,x
        adc PROD+2
        sta T+2,x
        lda T+3,x
        adc PROD+3
        sta T+3,x
        bcc @r
        inc T+4,x                       ; (at X = 4 nothing is left over)
        bne @r
        inc T+5,x
@r:     rts
@part:  lda LA,x
        sta MULA
        lda LA+1,x
        sta MULA+1
        lda LH,y
        sta MULB
        lda LH+1,y
        sta MULB+1
        rts
l_mul:  jsr product
        ldx #3
@a:     lda T,x
        sta LH,x
        dex
        bpl @a
        rts
signs:  lda LA+3                        ; both without theirs;  sign: that of a product, sign2: the left one's
        sta sign2
        eor LH+3
        sta sign
        bit LA+3
        bpl @a
        ldx #LA
        jsr neg
@a:     jmp l_abs
signed: bit sign
        bpl negr
        jmp l_neg
l_qmul: jsr toq
        jsr signs
        jsr product
        ldy #4
@a:     lsr T+5
        ror T+4
        ror T+3
        ror T+2
        ror T+1
        dey
        bne @a
        ldx #3
@b:     lda T+1,x
        sta LH,x
        dex
        bpl @b
        bra signed

; ---- divided by ----
; Q, which has six bytes, by LH: Y steps;  the result comes in Q, the rest in T
long_way: stz T
        stz T+1
        stz T+2
        stz T+3
@skip:  cpy #9                          ; eight at once while there is nothing at the top
        bcc @loop
        lda Q+5
        bne @loop
        ldx #4
@s:     lda Q,x
        sta Q+1,x
        dex
        bpl @s
        stz Q
        tya
        sec
        sbc #8
        tay
        bra @skip
@loop:  asl Q
        rol Q+1
        rol Q+2
        rol Q+3
        rol Q+4
        rol Q+5
        rol T
        rol T+1
        rol T+2
        rol T+3
        php
        sec
        lda T
        sbc LH
        sta W
        lda T+1
        sbc LH+1
        sta W+1
        lda T+2
        sbc LH+2
        tax
        lda T+3
        sbc LH+3
        bcs @fits
        plp
        bcc @no
        bra @yes
@fits:  plp
@yes:   sta T+3
        stx T+2
        lda W+1
        sta T+1
        lda W
        sta T
        inc Q
@no:    dey
        bne @loop
        rts
quotient: lda LH                        ; LA / LH without signs: LH, and the rest in T
        ora LH+1
        ora LH+2
        ora LH+3
        bne @a
        lda #$02
        jmp rterror
@a:     lda LA+2
        ora LA+3
        ora LH+2
        ora LH+3
        bne @long
        lda LH                          ; both are small: the K2 can do that by itself
        sta DIVD
        lda LH+1
        sta DIVD+1
        lda LA
        sta DIVN
        lda LA+1
        sta DIVN+1
        lda QUOT
        sta LH
        lda QUOT+1
        sta LH+1
        lda REST
        sta T
        lda REST+1
        sta T+1
        stz T+2
        stz T+3
        rts
@long:  ldx #3                          ; (the four bytes at the top)
@b:     lda LA,x
        sta Q+2,x
        dex
        bpl @b
        stz Q
        stz Q+1
        ldy #32
        jsr long_way
        ldx #3
@c:     lda Q,x
        sta LH,x
        dex
        bpl @c
        rts
l_div:  jsr signs
        jsr quotient
        jmp signed
l_mod:  jsr signs
        jsr quotient
        jsr rest
        lda sign2
        sta sign
        jmp signed
l_udiv: jmp quotient
l_umod: jsr quotient
rest:   ldx #3
@a:     lda T,x
        sta LH,x
        dex
        bpl @a
        rts
l_qdiv: jsr toq
        jsr signs
        lda LH
        ora LH+1
        ora LH+2
        ora LH+3
        beq nought
        stz Q+4                         ; LA times 4096, in six bytes
        stz Q+5
        ldx #3
@a:     lda LA,x
        sta Q,x
        dex
        bpl @a
        ldx #4
@b:     lda Q,x
        sta Q+1,x
        dex
        bpl @b
        stz Q
        ldy #4
@c:     asl Q+1
        rol Q+2
        rol Q+3
        rol Q+4
        rol Q+5
        dey
        bne @c
        ldy #48
        jsr long_way
        ldx #3
@d:     lda Q,x
        sta LH,x
        dex
        bpl @d
        jmp signed
nought: lda #$02
        jmp rterror

; Q8.8: AX / R
l_qdiv8: stx sign
        cpx #$80
        bcc @a
        jsr negate
@a:     sta DIVN
        stx DIVN+1
        lda R
        ora R+1
        beq nought
        lda R+1
        eor sign
        sta sign
        lda R
        ldx R+1
        bpl @b
        jsr negate
@b:     sta DIVD
        stx DIVD+1
        sta L
        stx L+1
        lda QUOT                        ; before the point
        sta W2+1
        lda REST
        sta W
        lda REST+1
        sta W+1
        ldy #8                          ; behind it, bit by bit
@c:     asl W
        rol W+1
        bcs @s
        lda W
        cmp L
        lda W+1
        sbc L+1
        bcc @d
@s:     lda W
        sec
        sbc L
        sta W
        lda W+1
        sbc L+1
        sta W+1
        sec
@d:     rol W2
        dey
        bne @c
        lda W2
        ldx W2+1
        bit sign
        bpl @r
        jmp negate
@r:     rts

; ---- from one kind to another ----
l_u2f:  stz sign
        bra tof
l_2f:   lda LH+3                        ; LH to the real in hand
        sta sign
        bpl tof
        jsr l_neg
tof:    ldx #3
@a:     lda LH,x
        sta T,x
        dex
        bpl @a
        lda #$A0
        sta FAC
        lda T
        sta FM+1
        lda T+1
        sta FM+2
        lda T+2
        sta FM+3
        lda T+3
        sta FM+4
        stz FM
        lda sign
        and #$80
        sta FS
        jmp norm
l_q2f:  jsr l_2f
        lda FAC
        beq @r
        sec
        sbc #12
        sta FAC
@r:     rts
l_q82f: jsr i2f
        lda FAC
        beq @r
        sec
        sbc #8
        sta FAC
@r:     rts
l_f2q8: ldx #8
        jsr up_by
        jsr l_f2lr
        lda LH+1                        ; does it fit into two bytes?
        asl
        lda #0
        adc #$FF
        eor #$FF
        cmp LH+2
        bne large
        cmp LH+3
        bne large
        lda LH
        ldx LH+1
        rts
up_by:  lda FAC
        beq @r
        txa
        clc
        adc FAC
        bcs large
        sta FAC
@r:     rts
l_f2q:  ldx #12
        jsr up_by
l_f2lr: lda FAC                         ; the nearest
        beq l_f2l
        lda FS
        sta AS
        lda #$80
        sta ARG
        sta AM+4
        stz AM+3
        stz AM+2
        stz AM+1
        stz AM
        jsr addaf
l_f2l:  lda FS                          ; the real in hand to LH, without what is behind the point
        sta sign
        lda FAC
        cmp #$81
        bcs @a
        stz LH
        stz LH+1
        stz LH+2
        stz LH+3
        rts
@a:     cmp #$A1
        bcs large
        eor #$FF
        sec
        adc #$A0
        tay                             ; so many bits are too many
        ldx #0
@b:     lda FM+1,x                      ; (LH begins before that: from the lowest up nothing is lost)
        sta LH,x
        inx
        cpx #4
        bne @b
@eight:     cpy #8
        bcc @c
        lda LH+1
        sta LH
        lda LH+2
        sta LH+1
        lda LH+3
        sta LH+2
        stz LH+3
        tya
        sbc #8
        tay
        bra @eight
@c:     dey
        bmi @d
        lsr LH+3
        ror LH+2
        ror LH+1
        ror LH
        bra @c
@d:     jmp signed
large:  lda #$92
        jmp rterror
l_q8toq: sta LH
        stx LH+1
        txa
        asl
        lda #0
        bcc @a
        dec a
@a:     sta LH+2
        sta LH+3
        ldx #LH
        jmp up4
l_qtoq8: ldy #4
@a:     lsr LH+2
        ror LH+1
        ror LH
        dey
        bne @a
        lda LH
        ldx LH+1
        rts
l_itoq: ldx #LH
        jsr up8
        ldx #LH
        jmp up4
l_qround: lda #8                        ; the nearest whole number
        .byte $2C
l_qtrunc: lda #0                        ; and that without what is behind the point
        pha
        lda LH+3
        sta sign
        jsr l_abs
        pla
        clc
        adc LH+1
        sta LH+1
        bcc @a
        inc LH+2
        bne @a
        inc LH+3
@a:     ldy #4
@b:     lsr LH+3
        ror LH+2
        ror LH+1
        dey
        bne @b
        lda LH+1
        sta LH
        lda LH+2
        sta LH+1
        lda LH+3
        sta LH+2
        stz LH+3
        jsr signed
        lda LH
        ldx LH+1
        rts
; the left one LA with the real in hand.  X: 4 * what is done (+ - * / and comparing) + what LA is: 0 longint, 1 cardinal, 2 Q12.12, 3 Q8.8
l_mix:  phx
        ldx #6
@a:     lda FAC,x
        sta Q,x
        dex
        bpl @a
        ldx #3
@b:     lda LA,x
        sta LH,x
        dex
        bpl @b
        pla
        pha
        and #3
        tax
        beq @s
        dex
        beq @u
        phx
        jsr l_2f
        plx
        lda FAC
        beq @c
        sec
        dex
        beq @twelve
        sbc #8
        bra @e
@twelve:    sbc #12
@e:     sta FAC
        bra @c
@s:     jsr l_2f
        bra @c
@u:     jsr l_u2f
@c:     ldx #6
@d:     lda FAC,x
        sta ARG,x
        lda Q,x
        sta FAC,x
        dex
        bpl @d
        pla
        lsr
        lsr
        beq @add
        dec a
        beq @sub
        dec a
        beq @mul
        dec a
        beq @div
        jmp cmpaf
@sub:   jsr fneg
@add:   jmp addaf
@mul:   jmp mulaf
@div:   jmp divaf

; ---- to be read ----
; the digits of LA, which is lost, to nb from Y on
ldigits: ldx #3
        lda #0
        clc                             ; (0: nothing is left of it)
        stz W
@a:     sta DIVN+1                      ; each byte, with what was left of the one above
        lda LA,x
        sta DIVN
        lda #10
        sta DIVD
        stz DIVD+1
        lda QUOT
        sta LA,x
        ora W
        sta W
        lda REST
        dex
        bpl @a
        ora #'0'
        sta nb,y
        iny
        lda W
        bne ldigits
        rts
; R in a field of AX;  W: $80 below zero may be
l_wintw: sta @w+1
        stx @x+1
        lda R
        sta LA
        lda R+1
        sta LA+1
        stz LA+2
        stz LA+3
        ldy W
        beq @u
        asl
        bcc @u
        lda #$FF
        sta LA+2
        sta LA+3
@u:     phy
@w:     lda #0
        sta R
@x:     lda #0
        sta R+1
        ply
        beq l_wulong
l_wlong: lda LA+3                       ; LA in a field of R
        sta sign
        bpl wdig
        ldx #LA
        jsr neg
        bra wdig
l_wulong: stz sign
wdig:   ldy #0
        jsr ldigits
wsign:  bit sign
        bpl @a
        lda #'-'
        sta nb,y
        iny
@a:     phy
        lda R
        ldx R+1
        jsr field
        ply
@w:     dey
        lda nb,y
        jsr putc
        cpy #0
        bne @w
        rts
; the Q12.12 LA in a field of R, with up to X digits behind the point, but no more than it needs;  X + $80: with just X digits
l_wq:   stx exact
        ldy #0
        txa
        and #$7F
@p:     cmp #5                          ; there are not more than four;  zeros behind them
        bcc @q
        cpy #8
        bcs @o
        pha
        lda #'0'
        sta nb,y
        pla
        iny
@o:     dec a
        bra @p
@q:     sta point
        sty extra
        ldx #3
@v:     lda LA,x
        sta LH,x
        dex
        bpl @v
        lda LH+3
        sta sign
        jsr l_abs
        lda LH
        sta MULA
        lda LH+1
        and #15
        sta MULA+1
        lda point
        asl
        tax
        lda @tens,x
        sta MULB
        lda @tens+1,x
        sta MULB+1
        clc                             ; the nearest: (n + 2048) / 4096
        lda PROD+1
        adc #8
        sta W
        lda PROD+2
        adc #0
        sta W+1
        lda PROD+3
        adc #0
        sta W2
        ldy #4
@s:     lsr W2
        ror W+1
        ror W
        dey
        bne @s
        lda W                           ; all of it?  then the number before the point is one more
        cmp @tens,x
        bne @a
        lda W+1
        cmp @tens+1,x
        bne @a
        stz W
        stz W+1
        clc
        lda LH+1
        adc #16
        sta LH+1
        bcc @a
        inc LH+2
        bne @a
        inc LH+3
@a:     ldy extra
        lda point
        beq @i
        clc
        adc extra
        sta point
        lda W
        sta LA
        lda W+1
        sta LA+1
        stz LA+2
        stz LA+3
        jsr ldigits
        lda #'0'
@z:     cpy point
        bcs @y
        sta nb,y
        iny
        bra @z
@y:     bit exact
        bmi @c
@b:     lda nb                          ; no zeros at the end, but one digit always
        cmp #'0'
        bne @c
        cpy #1
        beq @c
        ldx #0
@d:     lda nb+1,x
        sta nb,x
        inx
        cpx point
        bcc @d
        dey
        bra @b
@c:     lda #'.'
        sta nb,y
        iny
@i:     phy
        ldx sign                        ; (l_qtrunc puts its own there)
        phx
        jsr l_qtrunc
        plx
        stx sign
        ldx #3
@e:     lda LH,x
        sta LA,x
        dex
        bpl @e
        ply
        jsr ldigits
        jmp wsign
@tens:  .word 1,10,100,1000,10000

; the word in STRBUF as a whole number: LH.  A: 0, or at which letter it goes wrong
l_parse: stz LH
        stz LH+1
        stz LH+2
        stz LH+3
        stz sign
        lda STRBUF
        beq @r
        ldy #1
        lda STRBUF,y
        cmp #'-'
        bne @a
        sta sign
        jsr @next
        bcs @end
@a:     cmp #'$'
        beq @hex
@dec:   sec
        sbc #'0'
        cmp #10
        bcs @bad
        pha
                                        ; times ten: times four, and once more, and that twice
        lda LH+3
        cmp #$1A
        bcs @bad1
        ldx #3
@b:     lda LH,x
        sta LA,x
        dex
        bpl @b
        jsr @twice
        jsr @twice
        phy
        jsr l_add
        ply
        jsr @twice
        bcs @bad1
        pla
        clc
        adc LH
        sta LH
        bcc @d
        inc LH+1
        bne @d
        inc LH+2
        bne @d
        inc LH+3
        beq @bad
@d:     jsr @next
        bcc @dec
@end:   lda sign
        beq @r
        jsr l_neg
        lda #0
@r:     rts
@bad1:  pla
@bad:   tya
        rts
@next:  iny                             ; the carry: that was all
        lda STRBUF
        beq @n
        dey
        cpy STRBUF
        iny
        bcs @n
        lda STRBUF,y
@n:     rts
@twice: asl LH
        rol LH+1
        rol LH+2
        rol LH+3
        rts
@hex:   jsr @next
        bcs @end
        cmp #'a'
        bcc @h
        sbc #32
@h:     sec
        sbc #'0'
        cmp #10
        bcc @hd
        sbc #7
        cmp #10
        bcc @bad
        cmp #16
        bcs @bad
@hd:    pha
        lda LH+3
        cmp #16
        bcs @bad1
        phy
        ldx #LH
        jsr up4
        ply
        pla
        ora LH
        sta LH
        bra @hex

; ---- lines on the screen, which found no room elsewhere: the lines from this one on move down, or up over this one ----
l_insline: jsr line0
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
l_delline: jsr line0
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
long_end:
