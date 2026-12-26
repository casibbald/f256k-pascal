; real.s: real numbers.
;
; In memory a real has six bytes: the exponent + 128 (0: the number is zero), then the fraction from its lowest byte to its highest, 40 bits.
; The fraction is between a half and one, so its first bit is always set; in its place stands the sign.
; Every result is cut off, not rounded, after 40 bits: Turbo Pascal does it so, and only thus do both print the same digits.

        .export fld,fst,fpush,flit,i2f,i2push,fadd,fsub,fmul,fdiv,fcmp,fneg,fabs,trunc,round,int,frac,sqrt,sqr,exp,ln,sin,cos,arctan,tens

fld:    sta P1                          ; from AX
        stx P1+1
fldp:   ldy #5
        lda (P1),y
        tax
        and #$80
        sta FS
        txa
        ora #$80
        sta FAC,y
        dey
@a:     lda (P1),y
        sta FAC,y
        dey
        bpl @a
        rts
aldp:   ldy #5                          ; the other one, from P1
        lda (P1),y
        tax
        and #$80
        sta AS
        txa
        ora #$80
        sta ARG,y
        dey
@a:     lda (P1),y
        sta ARG,y
        dey
        bpl @a
        rts
fst:    sta P1                          ; to AX
        stx P1+1
fstp:   ldy #5
        lda FAC,y
        and #$7F
        ora FS
        ldx FAC
        bne @a
        txa
        sta (P1),y
        dey
@z:     sta (P1),y
        dey
        bpl @z
        rts
@a:     sta (P1),y
        dey
@b:     lda FAC,y
        sta (P1),y
        dey
        bpl @b
        rts
fpush:  lda SP                          ; onto the stack
        sta P1
        ldx SP+1
        stx P1+1
        jsr fstp
        clc
        lda SP
        adc #6
        sta SP
        bcc @a
        inc SP+1
@a:     rts
apop:   sec                             ; from the stack to the other one
        lda SP
        sbc #6
        sta SP
        sta P1
        lda SP+1
        sbc #0
        sta SP+1
        sta P1+1
        bra aldp
flit:   clc                             ; jsr flit   .res 6
        pla
        adc #1
        sta P1
        pla
        adc #0
        sta P1+1
        jsr fldp
        clc
        lda P1
        adc #6
        sta P1
        bcc @a
        inc P1+1
@a:     jmp (P1)

f2a:    ldx #6                          ; the one in hand becomes the other one
@a:     lda FAC,x
        sta ARG,x
        dex
        bpl @a
        rts
fzero:  stz FAC
        stz FS
        rts
fone:   lda #$81
        sta FAC
        lda #$80
        sta FM+4
        stz FM+3
        stz FM+2
        stz FM+1
        stz FM
        stz FS
        rts

i2f:    stz FS                          ; the whole number AX
        cpx #$80
        bcc @a
        jsr negate
        ldy #$80
        sty FS
@a:     sta FM+3
        stx FM+4
        stz FM
        stz FM+1
        stz FM+2
        ora FM+4
        beq fzero
        ldy #$90
        lda FM+4
        bne @c
        lda FM+3
        sta FM+4
        stz FM+3
        ldy #$88
        lda FM+4
@c:     bmi @d
@e:     dey
        asl FM+3
        rol FM+4
        bpl @e
@d:     sty FAC
        rts
i2push: pha                             ; the same, onto the stack; the one in hand stays
        ldy #6
@a:     lda FAC,y
        sta T,y
        dey
        bpl @a
        pla
        jsr i2f
        jsr fpush
        ldy #6
@b:     lda T,y
        sta FAC,y
        dey
        bpl @b
        rts

fneg:   lda FS
        eor #$80
        sta FS
        rts
fabs:   stz FS
        rts

fsub:   jsr fneg                        ; stack - FAC
fadd:   jsr apop                        ; stack + FAC
; FAC := ARG + FAC
addaf:  lda ARG
        beq @rts
        lda FAC
        bne @both
        jmp a2f
@both:  lda ARG
        sec
        sbc FAC
        beq @same
        bcs @swap                       ; the larger exponent must be in FAC
        eor #$FF
        inc a
        bra @shift
@swap:  tay
        ldx #6
@x:     lda FAC,x
        pha
        lda ARG,x
        sta FAC,x
        pla
        sta ARG,x
        dex
        bpl @x
        tya
@shift: cmp #40
        bcs @rts                        ; too small to count
@by8:   cmp #8
        bcc @bits
        ldx AM+1
        stx AM
        ldx AM+2
        stx AM+1
        ldx AM+3
        stx AM+2
        ldx AM+4
        stx AM+3
        stz AM+4
        sbc #8
        bra @by8
@bits:  tax
        beq @same
@b:     lsr AM+4
        ror AM+3
        ror AM+2
        ror AM+1
        ror AM
        dex
        bne @b
@same:  lda FS
        eor AS
        bmi @minus
        clc
        ldx #251
@p:     lda FM+5-256,x                  ; (FM - 251)
        adc AM+5-256,x
        sta FM+5-256,x
        inx
        bne @p
        bcc @rts
        ror FM+4
        ror FM+3
        ror FM+2
        ror FM+1
        ror FM
        inc FAC
        beq overflow
@rts:   rts
@minus: sec
        ldx #251
@m:     lda FM+5-256,x
        sbc AM+5-256,x
        sta FM+5-256,x
        inx
        bne @m
        bcs norm
        lda FS                          ; below zero: turn it round
        eor #$80
        sta FS
        sec
        ldx #251
@n:     lda #0
        sbc FM+5-256,x
        sta FM+5-256,x
        inx
        bne @n
norm:   ldy #5                          ; move the first set bit to the top
@by8:   lda FM+4
        bne @bits
        ldx FM+3
        stx FM+4
        ldx FM+2
        stx FM+3
        ldx FM+1
        stx FM+2
        ldx FM
        stx FM+1
        stz FM
        lda FAC
        sec
        sbc #8
        bcc @zero
        sta FAC
        dey
        bne @by8
@zero:  jmp fzero
@bits:  bmi @ok
@l:     dec FAC
        beq @zero
        asl FM
        rol FM+1
        rol FM+2
        rol FM+3
        rol FM+4
        bpl @l
@ok:    lda FAC
        beq @zero
        rts
overflow: lda #$01
        jmp rterror
a2f:    ldx #6
@a:     lda ARG,x
        sta FAC,x
        dex
        bpl @a
        rts

; FAC := ARG * FAC.  Three pieces each, 16 + 16 + 8 bits, multiplied by the K2.
fmul:   jsr apop
mulaf:  lda FAC
        beq @zero
        lda ARG
        beq @zero
        lda FS
        eor AS
        sta FS
        ldx #9
@clr:   stz Q,x
        dex
        bpl @clr
        lda AM
        sta MULA
        lda AM+1
        sta MULA+1
        lda FM
        ldy FM+1
        ldx #0
        jsr @part
        lda FM+2
        ldy FM+3
        ldx #2
        jsr @part
        lda FM+4
        ldy #0
        ldx #4
        jsr @part
        lda AM+2
        sta MULA
        lda AM+3
        sta MULA+1
        lda FM
        ldy FM+1
        ldx #2
        jsr @part
        lda FM+2
        ldy FM+3
        ldx #4
        jsr @part
        lda FM+4
        ldy #0
        ldx #6
        jsr @part
        lda AM+4
        sta MULA
        stz MULA+1
        lda FM
        ldy FM+1
        ldx #4
        jsr @part
        lda FM+2
        ldy FM+3
        ldx #6
        jsr @part
        lda FM+4
        sta MULB
        stz MULB+1
        clc
        lda PROD
        adc Q+8
        sta FM+3
        lda PROD+1
        adc Q+9
        sta FM+4
        lda Q+7
        sta FM+2
        lda Q+6
        sta FM+1
        lda Q+5
        sta FM
        clc                             ; the exponent
        lda FAC
        adc ARG
        tax
        lda #0
        adc #0
        cpx #$80
        sbc #0
        beq @fine
        bmi @zero
        jmp overflow                    ; (even when it would just fit after the last shift: so does Turbo Pascal)
@zero:  jmp fzero
@fine:  txa
        eor #$80
        sta FAC
        lda FM+4
        bmi @ok
        asl Q+4
        rol FM
        rol FM+1
        rol FM+2
        rol FM+3
        rol FM+4
        dec FAC
@ok:    lda FAC
        beq @zero
        rts
@part:  sta MULB
        sty MULB+1
        clc
        lda PROD
        adc Q,x
        sta Q,x
        lda PROD+1
        adc Q+1,x
        sta Q+1,x
        lda PROD+2
        adc Q+2,x
        sta Q+2,x
        lda PROD+3
        adc Q+3,x
        sta Q+3,x
        bcc @pr
@c:     inc Q+4,x
        bne @pr
        inx
        bra @c
@pr:    rts

; FAC := ARG / FAC
fdiv:   jsr apop
divaf:  lda FAC
        bne @a
        lda #$02
        jmp rterror
@a:     lda ARG
        beq @zero
        lda FS
        eor AS
        sta FS
        sec                             ; the exponent: ARG - FAC + 128, one more if the left fraction is not smaller
        lda ARG
        sbc FAC
        tax
        lda #0
        sbc #0
        sta W+1
        jsr @cmp
        lda #0
        rol
        sta W
        txa
        clc
        adc #$80
        tax
        lda W+1
        adc #0
        sta W+1
        txa
        clc
        adc W
        sta FAC
        lda W+1
        adc #0
        beq @fine
        bmi @zero
        jmp overflow
@zero:  jmp fzero
@fine:  lda FAC
        beq @zero
        ldx #4
@z:     stz Q,x
        dex
        bpl @z
        lda W
        bne @in
        jsr @twice
        bra @go
@in:    clc
@go:    ldy #40
@loop:  bcs @fits                       ; a bit went out at the top: it fits surely
        jsr @cmp
        bcc @no
@fits:  sec
        lda AM
        sbc FM
        sta AM
        lda AM+1
        sbc FM+1
        sta AM+1
        lda AM+2
        sbc FM+2
        sta AM+2
        lda AM+3
        sbc FM+3
        sta AM+3
        lda AM+4
        sbc FM+4
        sta AM+4
        sec
@no:    rol Q
        rol Q+1
        rol Q+2
        rol Q+3
        rol Q+4
        jsr @twice
        dey
        bne @loop
        ldx #4
@q:     lda Q,x
        sta FM,x
        dex
        bpl @q
        rts
@twice: asl AM
        rol AM+1
        rol AM+2
        rol AM+3
        rol AM+4
        rts
@cmp:   lda AM+4                        ; carry: AM >= FM
        cmp FM+4
        bne @d
        lda AM+3
        cmp FM+3
        bne @d
        lda AM+2
        cmp FM+2
        bne @d
        lda AM+1
        cmp FM+1
        bne @d
        lda AM
        cmp FM
@d:     rts

; stack ? FAC:  A = $FF, 0 or 1, and the flags with it
fcmp:   jsr apop
        lda FAC
        bne @a
        lda ARG
        beq @eq
        lda AS
        bmi @lt
        bra @gt
@a:     lda ARG
        bne @b
        lda FS
        bmi @gt
        bra @lt
@b:     lda AS
        eor FS
        beq @c
        lda AS
        bmi @lt
        bra @gt
@c:     lda ARG
        cmp FAC
        bne @d
        ldx #4
@l:     lda AM,x
        cmp FM,x
        bne @d
        dex
        bpl @l
@eq:    lda #0
        rts
@d:     lda AS                          ; carry: the left one is larger, without the signs
        bmi @e
        bcs @gt
@lt:    lda #$FF
        rts
@e:     bcs @lt
@gt:    lda #1
        rts

; to a whole number in AX: too large is error 92
round:  lda FAC
        beq trunc
        lda FS                          ; a half more, away from zero
        sta AS
        lda #$80
        sta ARG
        sta AM+4
        stz AM+3
        stz AM+2
        stz AM+1
        stz AM
        jsr addaf
trunc:  lda FAC
        cmp #$81
        bcs @a
        lda #0
        tax
        rts
@a:     cmp #$90
        bcc @b
        lda #$92
        jmp rterror
@b:     ldx FM+4
        stx W+1
        ldx FM+3
        stx W
        eor #$FF
        sec
        adc #$90
        tay
@c:     beq @d
        lsr W+1
        ror W
        dey
        bra @c
@d:     lda W
        ldx W+1
        bit FS
        bpl @e
        jmp negate
@e:     rts

int:    lda FAC                         ; without what is behind the point
        cmp #$81
        bcs @a
        jmp fzero
@a:     cmp #$A8
        bcs @rts
        sec
        sbc #$80                        ; so many bits stay
        ldx #4
@b:     cmp #8
        bcc @c
        sbc #8
        dex
        bpl @b
        rts
@c:     tay
        lda FM,x
        and @mask,y
        sta FM,x
@d:     dex
        bmi @rts
        stz FM,x
        bra @d
@rts:   rts
@mask:  .byte $00,$80,$C0,$E0,$F0,$F8,$FC,$FE
frac:   jsr fpush
        jsr int
        jmp fsub

sqr:    jsr f2a
        jmp mulaf

; The root, bit by bit: exact, and cut off.  Q: what is left (one byte before the point, five behind it), T: twice the root so far,
; ARG: the bit that is tried.  It fits if Q >= T + bit; then the root gets it.  Q doubles at each step, so the bit need not be squared.
sqrt:   lda FAC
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

exp:    lda FAC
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

ln:     lda FAC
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
        jsr divaf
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

cos:    lda #1
        bra sico
sin:    lda FAC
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

arctan: lda FAC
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
        jsr divaf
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
        jsr divaf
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

frandom: jsr step                       ; from 0 to just below 1
        stz FS
        lda #$80
        sta FAC
        stz FM
        ldx #3
@a:     lda SEED,x
        sta FM+1,x
        dex
        bpl @a
        jmp norm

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
        jmp divaf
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
