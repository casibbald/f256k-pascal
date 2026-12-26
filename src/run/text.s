; text.s: writing, reading, strings, sets.
;
; A string is its length and then its letters.  Strings under way lie on the stack, 256 bytes for each, whatever their length.

        .export wchr,wchrw,wint,wintw,wstr,wstrw,wbool,wboolw,wreal,wlit,nl,strbegin,strend
        .export rdline,rdint,rdbyte,rdchr,rdstr,rdreal,rdkey,eoln,eof
        .export spush,schr,scat,scatt,sasg,scmp,slen,scopy,spos,sdelete,sinsert,valint,valreal,schr1
        .export literal,sarr,scatc,spar,lchr,upper,setpar,setge
        .export setnew,setadd,setrange,setload,setstore,setin,setuni,setdif,setint,seteq,setle

putc:   bit OUTSTR
        bmi @s
        phx
        phy
        jsr p_putc
        ply
        plx
        rts
@s:     phx
        ldx STRBUF
        cpx #255
        beq @long
        inx
        stx STRBUF
        sta STRBUF,x
        plx
        rts
@long:  plx
        rts
pad:    lda W                           ; W spaces, if it is above zero
        beq @r
        bmi @big
@a:     lda #' '
        jsr putc
        dec W
        bne @a
@r:     rts
@big:   lda W+1
        bpl @a
        rts
; the spaces before Y letters in a field of AX
field:  sty W2
        sec
        sbc W2
        sta W
        txa
        sbc #0
        sta W+1
        bmi @r
        beq pad
        lda #255
        sta W
        bra pad
@r:     rts

nl:     lda #13
        jsr putc
        lda #10
        jmp putc
wchr = putc
wchrw:  ldy #1                          ; R in a field of AX
        jsr field
        lda R
        jmp putc
wbool:  sta R
        lda #0
        tax
wboolw: lsr R
        ldy #>@true
        sty R+1
        ldy #<@true
        bcs @a
        ldy #>@false
        sty R+1
        ldy #<@false
@a:     sty R
        bra wstrw
@true:  .byte 4,"TRUE"
@false: .byte 5,"FALSE"
        .byte 0
wlit:   pla                             ; jsr wlit   .byte length, letters
        clc
        adc #1
        sta R
        pla
        adc #0
        sta R+1
        clc
        lda (R)
        adc R                           ; the address of the last letter
        tay
        lda R+1
        adc #0
        pha
        phy
        lda R
        ldx R+1
wstr:   sta R
        stx R+1
        lda #0
        tax
wstrw:  pha                             ; the string at R in a field of AX
        lda (R)
        tay
        pla
        jsr field
        lda (R)
        beq @r
        tax
        ldy #0
@a:     iny
        lda (R),y
        jsr putc
        dex
        bne @a
@r:     rts

wint:   sta R
        stx R+1
        lda #0
        tax
wintw:  pha                             ; the whole number R in a field of AX
        phx
        lda R
        ldx R+1
        cpx #$80
        php
        bcc @a
        jsr negate
@a:     ldy #0
        sta DIVN
        stx DIVN+1
@d:     lda #10
        sta DIVD
        stz DIVD+1
        lda REST
        ora #'0'
        sta NUM,y
        iny
        lda QUOT
        ldx QUOT+1
        sta DIVN
        stx DIVN+1
        ora DIVN+1
        bne @d
        plp
        bcc @b
        lda #'-'
        sta NUM,y
        iny
@b:     plx
        pla
        phy
        jsr field
        ply
@w:     dey
        lda NUM,y
        jsr putc
        cpy #0
        bne @w
        rts
NUM:    .res 7

; the real on the stack, in a field of L, with AX digits behind the point; AX below 0 or above 24: with an exponent
wreal:  sta R
        stx R+1
        sec
        lda SP
        sbc #6
        sta SP
        sta P1
        lda SP+1
        sbc #0
        sta SP+1
        sta P1+1
        jsr fldp
        lda FS
        sta SIGN
        lda R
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
SIGN:   .byte 0

strbegin: pha                           ; str(...): what is written now goes to a string
        lda #$80
        sta OUTSTR
        stz STRBUF
        pla
        rts
strend: stz OUTSTR                      ; and that goes to R, at most L letters
        lda #<STRBUF
        ldx #>STRBUF
        jmp sasg

; ---- reading ----
; Each read or readln takes a new line, which can be corrected until RETURN is pressed.
rdline: stz INPOS
        ldy #0
@key:   phy
        jsr p_getkey
        ply
        cmp #13
        beq @end
        cmp #8
        beq @back
        cmp #127
        beq @back
        cmp #24
        beq @all
        cmp #26
        beq @eof
        cmp #32
        bcc @key
        cpy #126
        bcs @key
        sta LINE,y
        iny
        jsr putc
        bra @key
@back:  jsr @one
        bra @key
@all:   cpy #0
        beq @key
        jsr @one
        bra @all
@one:   cpy #0
        beq @no
        dey
        lda #8
        jsr putc
        lda #' '
        jsr putc
        lda #8
        jmp putc
@eof:   sta LINE,y
        iny
@end:   sty INLEN
        lda #$1A
        sta LINE,y
@no:    rts
eoln:   ldy INPOS
        cpy INLEN
        lda #0
        tax
        rol
        rts
eof:    ldx #0
        ldy INPOS
        cpy INLEN
        bcs @f
        lda LINE,y
        cmp #26
        beq @t
@f:     lda #0
        rts
@t:     lda #1
        rts

rdkey:  jsr p_getkey
        ldx #0
        rts
rdchr:  sta P1                          ; one letter to AX
        stx P1+1
        ldy INPOS
        lda LINE,y
        cpy INLEN
        bcs @e
        inc INPOS
        .byte $2C
@e:     lda #26
        sta (P1)
        rts
rdstr:  sta P1                          ; the rest of the line to AX, at most L letters
        stx P1+1
        ldx INPOS
        ldy #0
@a:     cpx INLEN
        bcs @e
        cpy L
        bcs @e
        lda LINE,x
        inx
        iny
        sta (P1),y
        bra @a
@e:     stx INPOS
        tya
        sta (P1)
        rts
; the next word of the line to STRBUF; none: do not come back to who called
word:   ldx INPOS
@s:     cpx INLEN
        bcs @none
        lda LINE,x
        cmp #33
        bcs @w
        inx
        bra @s
@w:     ldy #0
@a:     cpx INLEN
        bcs @e
        lda LINE,x
        cmp #33
        bcc @e
        inx
        iny
        sta STRBUF,y
        bra @a
@none:  stx INPOS
        pla
        pla
        rts
@e:     stx INPOS
        sty STRBUF
        lda #<STRBUF
        sta P3
        lda #>STRBUF
        sta P3+1
        rts
rdbyte: sta RES
        stx RES+1
        jsr word
        jsr toint
        beq valb
badread: lda #1
        sta rt_error_io
        lda #$10
        jmp rterror
valb:   lda L
        sta (RES)
        rts
rdint:  sta RES
        stx RES+1
        jsr word
        jsr toint
        bne badread
vali:   ldy #1
        lda L+1
        sta (RES),y
        bra valb
rdreal: sta RES
        stx RES+1
        jsr word
        jsr toreal
        bne badread
valr:   lda RES
        ldx RES+1
        jmp fst

; val(string at R, variable at L, place of the mistake at AX)
valargs: sta W
        stx W+1
        lda R
        sta P3
        lda R+1
        sta P3+1
        lda L
        sta RES
        lda L+1
        sta RES+1
        pla                             ; (this routine's caller, over the two that are kept)
        sta W2
        pla
        sta W2+1
        lda W+1
        pha
        lda W
        pha
        lda W2+1
        pha
        lda W2
        pha
        rts
valint: jsr valargs
        lda (P3)
        beq valok                       ; (nothing: all stays as it is)
        jsr toint
        bne valerr
        jsr vali
        bra valok
valreal: jsr valargs
        lda (P3)
        beq valok                       ; (nothing: all stays as it is)
        jsr toreal
        bne valerr
        jsr valr
valok:  lda #0
valerr: ply
        sty P1
        ply
        sty P1+1
        sta (P1)
        lda #0
        ldy #1
        sta (P1),y
        rts

; the string at P3 as a whole number in L;  A: 0, or where it goes wrong (and the flags with it)
toint:  stz L
        stz L+1
        lda (P3)
        beq @rts
        sta W2                          ; its length
        ldy #1
        stz W2+1                        ; $80: below zero
        lda (P3),y
        cmp #'-'
        bne @a
        ror W2+1                        ; (the carry is set)
        iny
        cpy W2
        beq @a0
        bcs @ok                         ; ("-" alone is 0, as in Turbo Pascal; to toreal too)
@a0:    lda (P3),y
@a:     cmp #'$'
        beq @hex
@loop:  lda (P3),y
        sec
        sbc #'0'
        cmp #10
        bcs @bad
        tax
        lda L+1                         ; * 10 + the digit
        cmp #26
        bcs @bad                        ; more than 16 bits: this digit is one too many
        sta W+1
        lda L
        asl
        rol W+1
        asl
        rol W+1
        clc
        adc L
        sta W
        lda W+1
        adc L+1
        asl W
        rol
        bcs @bad
        sta L+1
        txa
        clc
        adc W
        sta L
        lda L+1
        adc #0
        bcs @bad
        sta L+1
        iny
        lda L+1
        bmi @bad                        ; more than 32767: the place behind it
        cpy W2
        beq @loop
        bcc @loop
@end:   bit W2+1
        bpl @ok
        lda L
        ldx L+1
        jsr negate
        sta L
        stx L+1
@ok:    lda #0
@rts:   rts
@bad:   tya
        rts
@hex:   iny                             ; ("$" alone is 0, as in Turbo Pascal)
        cpy W2
        beq @h
        bcs @end
@h:     lda (P3),y
        jsr upper
        sec
        sbc #'0'
        cmp #10
        bcc @hd
        sbc #7
        cmp #10
        bcc @bad
        cmp #16
        bcs @bad
@hd:    ldx L+1
        cpx #16
        bcs @bad
        ldx #4
@hs:    asl L
        rol L+1
        dex
        bne @hs
        ora L
        sta L
        iny
        cpy W2
        beq @h
        bcc @h
        bra @end

upper:  cmp #'a'
        bcc @a
        cmp #'z'+1
        bcs @a
        and #$DF
@a:     rts

; the string at P3 as a real in FAC;  A as above
toreal: jsr fzero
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

; ---- strings ----
spush:  sta P1                          ; the string at AX onto the stack
        stx P1+1
        lda (P1)
        tay
        beq @z
@a:     lda (P1),y
        sta (SP),y
        dey
        bne @a
@z:     lda (P1)
        sta (SP)
grow:   inc SP+1
        lda SP+1
        inc a
        cmp HEAP+1
        bcs @full
        rts
@full:  lda #$FF
        jmp rterror
schr:   ldy #1                          ; the letter A as a string onto the stack
        sta (SP),y
        tya
        sta (SP)
        bra grow
scatc:  pha                             ; the letter A behind the string on top
        jsr top
        lda (P2)
        inc a
        beq toolong
        sta (P2)
        tay
        pla
        sta (P2),y
        rts
sarr:   sta P1                          ; Y letters at AX as a string onto the stack
        stx P1+1
        tya
        sta (SP)
        tax
        beq grow
        ldy #0
@a:     lda (P1),y
        iny
        sta (SP),y
        dex
        bne @a
        bra grow
spar:   sta P1                          ; the string at AX as a parameter of at most Y letters
        stx P1+1
        sty W
        lda (P1)
        cmp W
        bcc @a
        lda W
@a:     sta (SP)
        tay
        beq @z
@b:     lda (P1),y
        sta (SP),y
        dey
        bne @b
@z:     sec
        lda SP
        adc W
        sta SP
        bcc @r
        inc SP+1
@r:     rts
literal: pla                            ; jsr literal   .byte length, letters       their address to AX
        clc
        adc #1
        sta P1
        pla
        adc #0
        sta P1+1
        clc
        lda (P1)
        adc P1
        tay
        lda P1+1
        adc #0
        pha
        phy
        lda P1
        ldx P1+1
        rts
lchr:   sty @c+1                        ; the letter Y as a string to compare: its address to R
        ldy #<@c
        sty R
        ldy #>@c
        sty R+1
        rts
@c:     .byte 1,0
top:    ldy SP                          ; P2: the string on top
        sty P2
        ldy SP+1
        dey
        sty P2+1
        rts
scatt:  dec SP+1                        ; the two on top become one
        lda SP
        ldx SP+1
scat:   sta P1                          ; the string at AX behind the one on top
        stx P1+1
        jsr top
        clc
        lda (P2)
        sta W
        adc (P1)
        bcs toolong
        sta (P2)
append: lda (P1)                        ; the letters of P1 behind W letters of P2
        beq @r
        tax
        clc
        lda P2
        adc W
        sta P2
        bcc @b
        inc P2+1
@b:     ldy #0
@a:     iny
        lda (P1),y
        sta (P2),y
        dex
        bne @a
@r:     rts
toolong: lda #$10
        jmp rterror

sasg:   sta P1                          ; the string at AX to R, at most L letters
        stx P1+1
        lda (P1)
        cmp L
        bcc @a
        lda L
@a:     sta (R)
        tay
        beq @r
@b:     lda (P1),y
        sta (R),y
        dey
        bne @b
@r:     rts
schr1:  sta P1                          ; a letter from the string at AX, which must have just one
        stx P1+1
        lda (P1)
        cmp #1
        bne toolong
        tay
        lda (P1),y
        ldx #0
        rts
slen:   sta P1
        stx P1+1
        lda (P1)
        ldx #0
        rts
scmp:   sta P1                          ; string at R ? string at AX:  A = $FF, 0 or 1, and the flags with it
        stx P1+1
        lda (R)
        cmp (P1)
        bcc @a
        lda (P1)
@a:     tax
        beq @len
        ldy #0
@b:     iny
        lda (R),y
        cmp (P1),y
        bne @d
        dex
        bne @b
@len:   lda (R)
        cmp (P1)
        bne @d
        lda #0
        rts
@d:     bcc @lt
        lda #1
        rts
@lt:    lda #$FF
        rts

; where: 1 to 255, or error $11
place:  lda R+1
        bne @bad
        lda R
        beq @bad
        rts
@bad:   lda #$11
        jmp rterror
; copy: of the string on top, AX letters from the R-th on
scopy:  sta L
        stx L+1
        jsr place
        jsr top
        jsr clip
        sta (P2)
        tax
        beq @r
        ldy #1
@a:     phy
        ldy R
        lda (P2),y
        inc R
        ply
        sta (P2),y
        iny
        dex
        bne @a
@r:     rts
; A: how many of L letters there are from the R-th on in the string at P2
clip:   lda L+1
        bmi @none
        sec
        lda (P2)
        sbc R
        bcc @none
        inc a
        beq @some                       ; 256: cannot be
        ldx L+1
        bne @r
        cmp L
        bcc @r
@some:  lda L
@r:     rts
@none:  lda #0
        rts
; delete: from the string at P2.. AX letters from the R-th on; the string's address is in L
sdelete: ldy L
        sty P2
        ldy L+1
        sty P2+1
        sta L
        stx L+1
        jsr place
        jsr clip
        sta W
        beq @r
        sec
        lda (P2)
        tax
        sbc W
        sta (P2)
        clc
        lda R
        adc W
        sta W                           ; the first that stays (0: none)
        beq @r
        ldy R
@a:     cpx W
        bcc @r
        phy
        ldy W
        lda (P2),y
        ply
        sta (P2),y
        iny
        inc W
        bne @a
@r:     rts
; insert: the string at L into that at R, before the AX-th letter; it may have T letters
sinsert: sta W
        stx W+1
        ldy R
        sty P2
        ldy R+1
        sty P2+1
        sta R
        stx R+1
        jsr place
        lda (P2)
        cmp R
        bcs @in
        sta W                           ; behind the end: at the end
        inc a
        sta R
@in:    lda T                           ; put together on the stack:  the beginning, the new, the rest
        pha
        lda P2
        sta P3
        lda P2+1
        sta P3+1
        lda (P3)
        ldy R
        dey
        tya
        sta (SP)
        beq @new
@a:     lda (P3),y
        sta (SP),y
        dey
        bne @a
@new:   jsr grow
        lda L
        ldx L+1
        jsr scat
        jsr top
        sec                             ; the rest: from R to the end
        lda (P3)
        sbc R
        inc a
        beq @store
        sta W+1
        clc
        lda (P2)
        tay
        ldx W+1
@r:     iny
        beq @store0
        phy
        ldy R
        lda (P3),y
        ply
        sta (P2),y
        inc R
        dex
        bne @r
        tya
        sta (P2)
        bra @store
@store0: lda #255
        sta (P2)
@store: dec SP+1
        pla
        sta L
        lda P3
        sta R
        lda P3+1
        sta R+1
        lda SP
        ldx SP+1
        jmp sasg
; pos: where the string at R is in that at AX
spos:   sta P1
        stx P1+1
        lda (R)
        beq @no
        sta W
        ldx #1
@from:  txa                             ; the place of its last letter must not be behind the end
        dec a
        clc
        adc W
        bcs @no
        cmp (P1)
        beq @try
        bcs @no
@try:   stx W2
        ldy #0
@a:     iny
        lda (R),y
        sta W+1
        phy
        dey
        tya
        clc
        adc W2
        tay
        lda (P1),y
        ply
        cmp W+1
        bne @next
        cpy W
        bne @a
        lda W2
        ldx #0
        rts
@next:  ldx W2
        inx
        bne @from
@no:    lda #0
        tax
        rts

; ---- sets: 256 bits, 32 bytes, on the stack ----
setnew: ldy #31
        lda #0
@a:     sta (SP),y
        dey
        bpl @a
sgrow:  clc
        lda SP
        adc #32
        sta SP
        bcc @r
        inc SP+1
@r:     rts
settop: sec
        lda SP
        sbc #32
        sta P2
        lda SP+1
        sbc #0
        sta P2+1
        rts
BITS:   .byte 1,2,4,8,16,32,64,128
setadd: tax                             ; the element A into the set on top
        jsr settop
bitin:  txa
        lsr
        lsr
        lsr
        tay
        txa
        and #7
        phx
        tax
        lda BITS,x
        plx
        ora (P2),y
        sta (P2),y
        rts
setrange: tax                           ; all from R to A
        lda R+1
        bne @r
        stx W
        cpx R
        bcc @r
        jsr settop
@a:     ldx R
        jsr bitin
        lda R
        inc R
        cmp W
        bne @a
@r:     rts
; a set variable has only the bytes it needs: L of them, which are the bytes from L + 1 on of the 32
setload: sta P1
        stx P1+1
        phx
        jsr setnew
        plx
        jsr settop
        clc
        lda P2
        adc L+1
        sta P2
        bcc @b
        inc P2+1
@b:     ldy L
        dey
@a:     lda (P1),y
        sta (P2),y
        dey
        bpl @a
        rts
setstore: jsr setpop                    ; the set on top to R
        clc
        lda P2
        adc L+1
        sta P2
        bcc @b
        inc P2+1
@b:     ldy L
        dey
@a:     lda (P2),y
        sta (R),y
        dey
        bpl @a
        rts
setpop: jsr settop
        lda P2
        sta SP
        lda P2+1
        sta SP+1
        rts
setin:  jsr setpop                      ; is R in the set on top?
        lda R+1
        bne @no
        lda R
        lsr
        lsr
        lsr
        tay
        lda R
        and #7
        tax
        lda BITS,x
        and (P2),y
        beq @no
        lda #1
        ldx #0
        rts
@no:    lda #0
        tax
        rts
two:    jsr setpop                      ; P2: the upper one, P1: the lower one, which stays
        sec
        lda P2
        sbc #32
        sta P1
        lda P2+1
        sbc #0
        sta P1+1
        ldy #31
        rts
setuni: jsr two
@a:     lda (P1),y
        ora (P2),y
        sta (P1),y
        dey
        bpl @a
        rts
setint: jsr two
@a:     lda (P1),y
        and (P2),y
        sta (P1),y
        dey
        bpl @a
        rts
setdif: jsr two
@a:     lda (P2),y
        eor #$FF
        and (P1),y
        sta (P1),y
        dey
        bpl @a
        rts
; are they the same?  Is the lower one within the upper one?  Both go; 1 or 0
seteq:  jsr two
        jsr setdrop
@a:     lda (P1),y
        cmp (P2),y
        bne setno
        dey
        bpl @a
setyes: lda #1
        ldx #0
        rts
setle:  jsr two
        jsr setdrop
@a:     lda (P2),y
        eor #$FF
        and (P1),y
        bne setno
        dey
        bpl @a
        bra setyes
setno:  lda #0
        tax
        rts
setge:  jsr two
        jsr setdrop
@a:     lda (P1),y
        eor #$FF
        and (P2),y
        bne setno
        dey
        bpl @a
        bra setyes
; the set on top as a parameter: A bytes of it, from the X-th on
setpar: sta L
        phx
        jsr setpop
        plx
        clc
        txa
        adc P2
        sta P2
        bcc @b
        inc P2+1
@b:     ldy #0
@a:     lda (P2),y
        sta (SP),y
        iny
        cpy L
        bne @a
        tya
        clc
        adc SP
        sta SP
        bcc @r
        inc SP+1
@r:     rts
setdrop: lda P1
        sta SP
        lda P1+1
        sta SP+1
        rts
STRBUF: .res 256
LINE:   .res 128
