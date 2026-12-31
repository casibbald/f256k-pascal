; far.s: what a program needs less often.  It lies in a block of its own (FARS), seen at $2000 while it is called, so neither the beginning of the
; program nor what the program keeps there is in sight: strings come and go through STRBUF.  "far" in core.s leads here; Y says where to.
; Nothing in here is called straight from outside, and nothing in here calls something that comes back here by "far".
        .org $2000
        .word x_sqrt,x_exp,x_ln,x_sin,x_cos,x_arctan,x_wreal,x_toreal
        .word x_begin,x_open,x_close,x_flush,x_erase,x_rename,x_oldname,x_eof
        .word x_eoln,x_pos,x_size,x_seek,x_put,x_get,x_left,x_skip
        .word x_char,x_word,x_line,x_all,x_include,x_kreal,x_screen,x_claim,p_fopen,p_fread,p_fclose,x_textcolor,x_ground,x_window,x_save,x_boot,x_after,x_gotoxy,x_event,x_cursor,x_delay,x_clrscr,x_clreol,x_rdline,x_divaf

; The root, bit by bit: exact, and cut off.  Q: what is left (one byte before the point, five behind it), T: twice the root so far,
; ARG: the bit that is tried.  It fits if Q >= T + bit; then the root gets it.  Q doubles at each step, so the bit need not be squared.
x_sqrt:   lda FAC
        beq @rts
        bit FS
        bpl @a
        lda #$03
        jmp rterror
@rts:   rts
@a:     ldx #4
@b:     lda FM,x
        sta Q,x
        stz T,x
        stz ARG,x
        dex
        bpl @b
        stz Q+5
        stz T+5
        stz ARG+5
        lda #$80
        sta ARG+4
        lda FAC
        lsr
        bcs @odd
        asl Q
        rol Q+1
        rol Q+2
        rol Q+3
        rol Q+4
        rol Q+5
        clc
@odd:   adc #$40
        sta FAC
        ldy #40
@loop:  sec
        ldx #250
@try:   lda T+6-256,x
        ora ARG+6-256,x
        eor #$FF
        adc Q+6-256,x
        sta P1+6-256,x
        inx
        bne @try
        bcc @no
        ldx #5
@take:  lda P1,x
        sta Q,x
        dex
        bpl @take
        clc
        ldx #250
@set:   lda ARG+6-256,x
        rol
        ora T+6-256,x
        sta T+6-256,x
        inx
        bne @set
@no:    asl Q
        rol Q+1
        rol Q+2
        rol Q+3
        rol Q+4
        rol Q+5
        lsr ARG+4
        ror ARG+3
        ror ARG+2
        ror ARG+1
        ror ARG
        dey
        bne @loop
        lsr T+5
        ldx #4
@half:  lda T,x
        ror
        sta FM,x
        dex
        bpl @half
        rts

; ---- the others: near zero a polynomial, elsewhere what is known of the function ----
conarg: tya                             ; ARG := the constant with the number Y
        jmp tenarg
confac: jsr conarg
        jmp a2f
mulc:   jsr conarg
        jmp mulaf
addc:   jsr conarg
        jmp addaf
v0:     .res 28                         ; four reals to keep
keep0:  ldy #6
        .byte $2C                       ; (skips the next)
keep1:  ldy #13
        .byte $2C
keep2:  ldy #20
        .byte $2C
keep3:  ldy #27
        ldx #6
@a:     lda FAC,x
        sta v0,y
        dey
        dex
        bpl @a
        rts
arg0:   ldy #6
        .byte $2C
arg1:   ldy #13
        .byte $2C
arg2:   ldy #20
        .byte $2C
arg3:   ldy #27
        ldx #6
@a:     lda v0,y
        sta ARG,x
        dey
        dex
        bpl @a
        rts
poly:   sta W2                          ; ((c0 * x + c1) * x + c2) ...    x: FAC;  Y: where c0 is;  A: how many more
        sty W2+1
        jsr keep0
        ldy W2+1
        jsr confac
@a:     jsr arg0
        jsr mulaf
        inc W2+1
        ldy W2+1
        jsr addc
        dec W2
        bne @a
        rts

x_exp:    lda FAC
        beq @one
        cmp #$88
        bcs @large
        jsr keep1
        ldy #c_log2e
        jsr mulc
        jsr round
        pha                             ; n;  then x - n * ln 2, in two steps
        jsr i2f
        jsr fneg
        jsr keep2
        ldy #c_ln2a
        jsr mulc
        jsr arg1
        jsr addaf
        jsr keep1
        jsr arg2
        jsr a2f
        ldy #c_ln2b
        jsr mulc
        jsr arg1
        jsr addaf
        lda FAC
        beq @near
        ldy #c_exp
        lda #c_expn
        jsr poly
        bra @n
@near:  jsr fone
@n:     pla
        bmi @down
        clc
        adc FAC
        bcs @over
        sta FAC
        rts
@down:  clc
        adc FAC
        bcc @zero
        beq @zero
        sta FAC
        rts
@one:   jmp fone
@large: bit FS
        bmi @zero
@over:  jmp overflow
@zero:  jmp fzero

x_ln:     lda FAC
        beq @bad
        bit FS
        bmi @bad
        sec
        sbc #$80
        pha                             ; x = fraction * 2 ^ k
        lda #$80
        sta FAC
        lda FM+4
        cmp #$B5
        bcs @a
        inc FAC                         ; below the root of a half: twice that
        pla
        dec a
        pha
@a:     jsr keep1
        ldy #c_one
        jsr addc
        jsr keep2
        jsr arg1
        jsr a2f
        ldy #c_m1
        jsr addc
        jsr keep1                       ; (x - 1) / (x + 1)
        jsr arg2
        jsr a2f
        jsr arg1
        jsr x_divaf
        jsr keep1
        lda FAC
        beq @m
        jsr sqr
        ldy #c_ln
        lda #c_lnn
        jsr poly
        jsr arg1
        jsr mulaf
        jsr keep1
@m:     pla
        beq @end
        ldx #0
        cmp #0
        bpl @p
        dex
@p:     jsr i2f
        jsr keep2
        ldy #c_ln2b
        jsr mulc
        jsr arg1
        jsr addaf
        jsr keep1
        jsr arg2
        jsr a2f
        ldy #c_ln2a
        jsr mulc
        jsr arg1
        jsr addaf
@end:   rts
@bad:   lda #$04
        jmp rterror

x_cos:    lda #1
        bra sico
x_sin:    lda FAC
        beq @rts
        lda #0
        bra sico
@rts:   rts
sico:   pha                             ; which quarter of the circle, and how far from its beginning
        jsr keep1
        ldy #c_2pi
        jsr mulc
        lda FAC                         ; to the nearest: half more, and cut
        beq @q0
        ldy #c_half
        lda FS
        pha
        jsr conarg
        pla
        sta AS
        jsr addaf
        jsr int
        lda FAC
        bne @some
@q0:    jsr fzero
        jsr keep2
        jsr arg1
        jsr a2f
        lda #0
        bra @have
@some:  jsr keep2
        jsr fneg
        jsr keep3
        ldy #c_pi2a
        jsr mulc
        jsr arg1
        jsr addaf
        jsr keep1
        jsr arg3
        jsr a2f
        ldy #c_pi2b
        jsr mulc
        jsr arg1
        jsr addaf
        jsr keep1
        jsr arg2                        ; n mod 4: the last bits before the point
        jsr a2f
        lda FAC
        cmp #$A9
        bcs @even
        sec
        lda #$A8
        sbc FAC                         ; so many bits behind the point
        tay
        ldx #0
@by8:   cpy #8
        bcc @by1
        inx
        tya
        sbc #8
        tay
        bra @by8
@by1:   lda FM,x
        sta W
        lda #0
        cpx #4
        bcs @top
        lda FM+1,x
@top:   sta W+1
@sh:    dey
        bmi @got
        lsr W+1
        ror W
        bra @sh
@got:   lda W
        and #3
        bit FS
        bpl @pos
        eor #3
        inc a
@pos:   bra @n4
@even:  lda #0
@n4:    pha
        jsr arg1
        jsr a2f
        pla
@have:  sta W
        jsr keep1
        pla                             ; the cosine is the sine one quarter on
        clc
        adc W
        pha
        lsr
        bcs @cos
        lda FAC
        beq @sign
        jsr sqr
        lda FAC
        beq @tiny
        ldy #c_sin
        lda #c_sinn
        jsr poly
        jsr arg1
        jsr mulaf
        bra @sign
@tiny:  jsr arg1
        jsr a2f
        bra @sign
@cos:   lda FAC
        beq @c1
        jsr sqr
        lda FAC
        beq @c1
        ldy #c_cos
        lda #c_cosn
        jsr poly
        bra @sign
@c1:    jsr fone
@sign:  pla
        and #2
        beq @end
        lda FAC
        beq @end
        jmp fneg
@end:   rts

x_arctan: lda FAC
        beq @rts
        lda FS
        pha
        stz FS
        lda #0
        pha                             ; what is to be added at the end: bit 0: pi / 6, bit 1: take it from pi / 2
        lda FAC
        cmp #$81
        bcc @a
        jsr f2a                         ; above one: that of 1 / x
        jsr keep1
        jsr fone
        jsr f2a
        jsr keep2
        jsr arg1
        jsr a2f
        jsr arg2
        jsr x_divaf
        pla
        lda #2
        pha
@a:     lda FAC
        cmp #$7F
        bcc @p
        bne @b
        lda FM+4
        cmp #$89
        bcc @p
@b:     jsr keep1                       ; above 0.268: 30 degrees back
        ldy #c_r3
        jsr addc
        jsr keep2
        jsr arg1
        jsr a2f
        ldy #c_r3
        jsr mulc
        ldy #c_m1
        jsr addc
        jsr keep3
        jsr arg2
        jsr a2f
        jsr arg3
        jsr x_divaf
        pla
        ora #1
        pha
@p:     jsr keep1
        lda FAC
        beq @m
        jsr sqr
        lda FAC
        beq @back
        ldy #c_atn
        lda #c_atnn
        jsr poly
        jsr arg1
        jsr mulaf
        bra @m
@back:  jsr arg1
        jsr a2f
@m:     pla
        pha
        lsr
        bcc @c
        ldy #c_pi6
        jsr addc
@c:     pla
        and #2
        beq @d
        jsr fneg
        ldy #c_pi2
        jsr addc
@d:     pla
        sta FS
@rts:   rts

; what wreal does after it took the number: FAC, SIGN, and the rest as there
x_wreal: lda R
        pha
        lda R+1
        pha
        lda L
        pha
        lda L+1
        pha
        lda FAC
        beq @zero
        jsr digits
        bra @have
@zero:  ldx #13
@z:     stz DIG,x
        dex
        bpl @z
        stz DEX
        stz SIGN
@have:  pla
        sta L+1
        pla
        sta L
        pla
        bne @expn
        pla
        cmp #25
        bcs @expo
        jmp @fixed
@expn:  pla
; with an exponent: as many digits as the field has room for, 1 to 10 behind the point
@expo:  sec
        lda L
        sbc #6
        tay
        lda L+1
        sbc #0
        bmi @few
        bne @many
        bit SIGN
        bpl @p
        dey
        beq @few
        bmi @few
@p:     cpy #1
        bcc @few
        cpy #10
        bcc @n
@many:  ldy #10
        .byte $2C
@few:   ldy #1
@n:     sty R
        tya
        inc a
        jsr rounded
        lda R                           ; how long: digit, point, digits, E+00, sign
        clc
        adc #6
        bit SIGN
        bpl @l
        inc a
@l:     tay
        jsr @width
        jsr @digit0
        lda #'.'
        jsr putc
        ldx #1
@e:     jsr @digit
        inx
        dec R
        bne @e
        lda #'E'
        jsr putc
        ldx #'+'
        lda DEX
        bpl @ep
        ldx #'-'
        eor #$FF
        inc a
@ep:    pha
        txa
        jsr putc
        pla
        ldx #'0'-1
        sec
@t:     inx
        sbc #10
        bcs @t
        adc #10
        pha
        txa
        jsr putc
        pla
        ora #'0'
        jmp putc
@digit0: bit SIGN
        bpl @dx
        lda #'-'
        jsr putc
@dx:    ldx #0
@digit: cpx #12
        bcs @d0
        lda DIG,x
        .byte $2C
@d0:    lda #0
        ora #'0'
        jmp putc
@width: lda L
        ldx L+1
        jmp field
; without: digits up to so many behind the point, but never more than eleven that count
@fixed: sta R
        clc
        adc DEX
        inc a
        bmi @none                       ; (DEX is above -40, R below 25)
        cmp #11
        bcc @r
        lda #11
@r:     jsr rounded
        bra @len
@none:  ldx #12
@nz:    stz DIG,x
        dex
        bpl @nz
        lda #$FF                        ; all is zero
        sta DEX
@len:   lda DEX
        bpl @i
        lda #0
@i:     inc a
        ldy R
        beq @j
        sec
        adc R
@j:     bit SIGN
        bpl @k
        inc a
@k:     tay
        jsr @width
        bit SIGN
        bpl @w
        lda #'-'
        jsr putc
@w:     ldx DEX
        bmi @lead
        inx
        stx W
        ldx #0
@int:   jsr @digit
        inx
        cpx W
        bne @int
        bra @point
@lead:  lda #'0'
        jsr putc
@point: lda R
        beq @done
        lda #'.'
        jsr putc
        ldx DEX
@f:     inx
        bmi @fz
        jsr @digit
        bra @fn
@fz:    lda #'0'
        jsr putc
@fn:    dec R
        bne @f
@done:  rts

; the string at P3 as a real in FAC;  A as above
x_toreal: jsr fzero
        lda (P3)
        bne @go
        rts
@go:    sta LEN
        stz POINT
        stz NEG
        lda #1
        sta AT
        stz COUNT
        jsr @look
        cmp #'-'
        bne @loop
        dec NEG
        inc AT
@loop:  jsr @look
        cmp #'.'
        beq @point
        sec
        sbc #'0'
        cmp #10
        bcs @rest
        pha                             ; FAC * 10 + the digit
        ldy #c_ten
        jsr mulc
        jsr keep0
        pla
        ldx #0
        jsr i2f
        jsr arg0
        jsr addaf
        inc COUNT
        lda POINT
        beq @n
        inc POINT
@n:     inc AT
        bra @loop
@point: lda POINT
        bne @bad
        inc POINT                       ; 1, and one more for each digit behind it
        inc AT
        bra @loop
@rest:  lda POINT
        beq @s
        lda #1
        sec
        sbc POINT
        jsr scale
@s:     jsr @look
        cmp #0
        beq @end
        jsr upper
        cmp #'E'
        bne @bad
        inc AT
        stz ENEG
        jsr @look
        cmp #'+'
        beq @sg
        cmp #'-'
        bne @e
        dec ENEG
@sg:    inc AT
@e:     stz COUNT
        ldx #0
@ed:    phx
        jsr @look
        plx
        sec
        sbc #'0'
        cmp #10
        bcs @ee
        sta W
        inc AT
        txa
        asl
        asl
        stx W+1
        adc W+1
        asl
        adc W
        tax
        inc COUNT
        lda COUNT
        cmp #2                          ; two digits at most
        bcc @ed
@ee:    lda COUNT
        beq @bad
        cpx #38                         ; from -38 to 37
        bcc @in
        bne @bad
        bit ENEG
        bpl @bad
@in:    lda AT
        dec a
        cmp LEN
        bne @bad
        txa
        bit ENEG
        bpl @up
        eor #$FF
        inc a
        bra @x
@up:    pha                             ; will it be too large?
        jsr tenarg
        clc
        lda ARG
        adc FAC
        ror
        cmp #$C0
        pla
        bcs @bad
@x:     jsr scale
@end:   lda FAC
        beq @fine
        lda NEG
        and #$80
        sta FS
@fine:  lda #0
        rts
@bad:   lda AT
        rts
@look:  ldy AT                          ; the letter at AT, 0 behind the last
        lda LEN
        cmp AT
        lda #0
        bcc @l
        lda (P3),y
@l:     rts
LEN:    .byte 0
AT:     .byte 0
POINT:  .byte 0
COUNT:  .byte 0
NEG:    .byte 0
ENEG:   .byte 0

; ---- decimal ----
; ten ^ A, for A from 0 to 38, into ARG
tenarg: sta W                           ; six bytes each; the other constants follow
        stz W+1
        asl
        adc W
        rol W+1
        asl
        rol W+1
        clc
        adc #<tens
        sta P1
        lda W+1
        adc #>tens
        sta P1+1
        jmp aldp
; FAC * 10 ^ A, with a sign
scale:  tay
        beq @rts
        bmi @down
@u:     cmp #39
        bcc @u1
        sbc #38
        pha
        lda #38
        jsr tenarg
        jsr mulaf
        pla
        bra @u
@u1:    jsr tenarg
        jmp mulaf
@down:  eor #$FF
        inc a
@d:     cmp #39
        bcc @d1
        sbc #38
        pha
        lda #38
        jsr @by
        pla
        bra @d
@d1:
@by:    pha
        ldx #6                          ; FAC / ten ^ A
@k:     lda FAC,x
        sta T,x
        dex
        bpl @k
        pla
        jsr tenarg
        jsr a2f
        ldx #6
@l:     lda T,x
        sta ARG,x
        dex
        bpl @l
        jmp x_divaf
@rts:   rts

; FAC, above zero, as twelve digits in DIG (0 to 9 each) and the power of ten of the first in DEX.
; Turbo Pascal guesses the power from the exponent, as (exponent * 77 + 5) / 256, and corrects that afterwards; so its last digits need the same.
digits: stz FS
        lda FAC
        sec
        sbc #$80
        ldx #0
        bcs @a
        dex
@a:     sta R
        stx R+1
        lda #77
        ldx #0
        jsr mul
        clc
        adc #5
        bcc @b
        inx
@b:     stx DEX
        txa
        eor #$FF
        inc a
        jsr scale
@low:   lda FAC
        cmp #$81
        bcs @high
        ldy #c_ten
        jsr mulc
        dec DEX
        bra @low
@high:  lda FAC                         ; ten or more?
        cmp #$84
        bcc @ok
        bne @div
        lda FM+4
        cmp #$A0
        bcc @ok
@div:   lda #$FF
        jsr scale
        inc DEX
        bra @high
@ok:    sec                             ; as a fixed number: the digit in the upper half of the highest byte, eight more bits below (in FAC)
        lda #$84
        sbc FAC
        tay
        stz FAC
@s:     dey
        bmi @dig
        lsr FM+4
        ror FM+3
        ror FM+2
        ror FM+1
        ror FM
        ror FAC
        bra @s
@dig:   ldx #0
@next:  lda FM+4
        lsr
        lsr
        lsr
        lsr
        sta DIG,x
        lda FM+4
        and #$0F
        sta FM+4
        ldy #5                          ; * 10
@c:     lda FAC,y
        sta Q,y
        dey
        bpl @c
        jsr @two
        jsr @two
        clc
        lda FAC
        adc Q
        sta FAC
        lda FM
        adc Q+1
        sta FM
        lda FM+1
        adc Q+2
        sta FM+1
        lda FM+2
        adc Q+3
        sta FM+2
        lda FM+3
        adc Q+4
        sta FM+3
        lda FM+4
        adc Q+5
        sta FM+4
        jsr @two
        inx
        cpx #12
        bne @next
        rts
@two:   asl FAC
        rol FM
        rol FM+1
        rol FM+2
        rol FM+3
        rol FM+4
        rts
DEX:    .byte 0
DIG:    .res 14

; keep A digits (0 to 11), rounded
rounded: tax
        lda DIG,x
        pha
        lda #0
        phx
@z:     sta DIG,x                       ; what follows is zero
        inx
        cpx #13
        bne @z
        plx
        pla
        cmp #5
        bcc @done
@up:    dex
        bmi @new
        inc DIG,x
        lda DIG,x
        cmp #10
        bcc @done
        stz DIG,x
        bra @up
@new:   lda #1
        sta DIG
        inc DEX
@done:  rts
