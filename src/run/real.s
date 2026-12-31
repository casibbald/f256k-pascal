; real.s: real numbers.
;
; In memory a real has six bytes: the exponent + 128 (0: the number is zero), then the fraction from its lowest byte to its highest, 40 bits.
; The fraction is between a half and one, so its first bit is always set; in its place stands the sign.
; Every result is cut off, not rounded, after 40 bits: Turbo Pascal does it so, and only thus do both print the same digits.

        .export apop,fld,fst,fpush,flit,i2f,i2push,u2f,u2push,fadd,fsub,fmul,fdiv,fcmp,fneg,fabs,trunc,round,int,frac,sqrt,sqr,exp,ln,sin,cos,arctan,tens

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

u2f:    stz FS                          ; the whole number AX, from 0 to 65535
        bra i2fa
i2f:    stz FS                          ; the whole number AX
        cpx #$80
        bcc i2fa
        jsr negate
        ldy #$80
        sty FS
i2fa:   sta FM+3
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
u2push: ldy #1
        bra i2pu
i2push: ldy #0                          ; the same, onto the stack; the one in hand stays
i2pu:   sty W2
        pha
        ldy #6
@a:     lda FAC,y
        sta T,y
        dey
        bpl @a
        pla
        ldy W2
        bne @u
        jsr i2f
        bra @p
@u:     jsr u2f
@p:     jsr fpush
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
cmpaf:  lda FAC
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

; ---- in the block that is only there when it is called: far.s ----
sqrt:   ldy #F_SQRT
        bra farj
exp:    ldy #F_EXP
        bra farj
ln:     ldy #F_LN
        bra farj
sin:    ldy #F_SIN
        bra farj
cos:    ldy #F_COS
        bra farj
arctan: ldy #F_ARCTAN
        bra farj
farj:   jmp far
low_end:
