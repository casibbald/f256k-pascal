; gfx.s: what the K2 can do beside letters: a picture of 320 x 240 dots, sprites, sound, joystick, keys that are held.
;
; It lies in the upper half of block 54, whose lower half is a part of the compiler, and is seen at $3000 while it is called, as far.s is at $2000.
; "gcall" in files.s leads here, with up to five whole numbers from the program's stack in G0 to G4.  A number comes back in AX.
; The picture is in blocks 16 to 25, the sprites' shapes in 26 to 31.
        .org $3000
G0      = $76
G1      = $78
G2      = $7A
G3      = $7C
G4      = $7E
GP      = $74                   ; a dot, seen at $A000
PICTURE = 16
SHAPES  = 26
SHAPES_N = 6
MOSTI   = 64                    ; images
        .word g_graph,g_text,g_clear,g_plot,g_draw,g_circle,g_box,g_dot,g_colour,g_load,g_sprite,g_hide,g_sound,g_quiet,g_joy,g_key,g_frame,g_begin,g_end
        .export gfx_end

on:     .byte 0                 ; 1: the picture is there
images: .byte 0                 ; how many there are
ilow:   .res MOSTI              ; where they begin, from the beginning of block 26
ihigh:  .res MOSTI
isize:  .res MOSTI              ; 0 to 3: 8, 16, 24, 32 dots

; ---- on and off ----
g_begin: stz on                         ; a program begins
        stz images
        stz SPILL+1                     ; (for which there is no room in core.s)
        stz OUTSTR
        stz INPOS
        stz INLEN
        stz FREE
        stz FREE+1
        stz STOPPED
        stz heap_on
        stz notes
        stz notes+1
        stz rt_error_code
        stz rt_error_io
        stz handler
        stz handler+1
        lda #$35
        sta SEED
        sta SEED+1
        sta SEED+2
        sta SEED+3
        stz iores
        stz fopens
        stz INF+1
        rts
g_end:                                  ; and ends: the picture can still be seen
g_quiet: stz IOPAGE
        lda #$9F
        sta $D608
        rts
g_text: stz IOPAGE
        lda #1
        sta $D000
        stz $D100
        stz on
hideall: ldx #0
@a:     stz $D900,x
        stz $DA00,x
        txa
        clc
        adc #8
        tax
        bne @a
        rts
g_graph: lda #0                         ; may its blocks be taken?
        jsr claim
        bcs @no
        jsr colours
        jsr g_clear
        stz IOPAGE
        jsr hideall
        stz $D101                       ; bitmap 0 at $020000, table of colours 0
        stz $D102
        lda #2
        sta $D103
        stz $D108
        stz $D110
        stz $D002                       ; it is on all layers
        stz $D003
        lda #1
        sta $D100
        sta on
        lda #$2F                        ; letters over it, picture, sprites
        sta $D000
        rts
@no:    lda #$FF                        ; files are there: no memory
        jmp rterror
; the store of blocks for files is in the block of far.s: take what lies between 16 and 31 from it.  Carry: some of it is in use
claim:  lda on
        bne @have
        ldy #F_CLAIM
        jmp far
@have:  clc
        rts
; table 0, for the picture: 0 to 15 as for letters, then 3 bits of red, 3 of green, 2 of blue;  table 1, for sprites: all 256 so, as SuperBASIC has them
colours: lda #1
        sta IOPAGE
        ldx #0
@a:     txa                             ; X * 4
        stz GP+1
        asl
        rol GP+1
        asl
        rol GP+1
        sta GP
        lda GP+1
        ora #$D4
        sta GP+1
        txa                             ; blue: 00, 55, aa, ff
        and #3
        tay
        lda @blue,y
        sta (GP)
        txa
        lsr
        lsr
        and #7
        tay
        lda @eight,y
        ldy #1
        sta (GP),y
        txa
        lsr
        lsr
        lsr
        lsr
        lsr
        tay
        lda @eight,y
        ldy #2
        sta (GP),y
        iny
        lda #$FF
        sta (GP),y
        lda GP+1                        ; the same to table 0
        eor #4
        sta G4+1
        lda GP
        sta G4
        ldy #3
@c:     lda (GP),y
        sta (G4),y
        dey
        bpl @c
        inx
        bne @a
        ldx #63
@d:     stz IOPAGE                      ; those of the letters
        lda $D800,x
        inc IOPAGE
        sta $D000,x
        dex
        bpl @d
        stz IOPAGE
        rts
@blue:  .byte 0,$55,$AA,$FF
@eight: .byte 0,$24,$49,$6D,$92,$B6,$DB,$FF
; colour G0 is red G1, green G2, blue G3 from now on
g_colour: jsr one
        lda G0
        stz GP+1
        asl
        rol GP+1
        asl
        rol GP+1
        sta GP
        lda GP+1
        ora #$D0
        sta GP+1
        lda G3
        sta (GP)
        ldy #1
        lda G2
        sta (GP),y
        iny
        lda G1
        sta (GP),y
        stz IOPAGE
        rts
one:    lda #1
        sta IOPAGE
        rts

; ---- dots ----
; GP: the dot G0, G1, seen at $A000.  Carry: it is outside
dot:    lda G1+1
        bne @out
        lda G1
        cmp #240
        bcs @out
        ldx G0+1
        beq @in
        dex
        bne @out
        lda G0
        cmp #64
        bcs @out
@in:    stz MULA+1                      ; * 320
        lda G1
        sta MULA
        lda #<320
        sta MULB
        lda #>320
        sta MULB+1
        clc
        lda PROD
        adc G0
        sta GP
        lda PROD+1
        adc G0+1
        tax
        lda PROD+2
        adc #0
        lsr                             ; the 17th bit
        txa
        ror
        lsr
        lsr
        lsr
        lsr
        clc
        adc #PICTURE
        sta SLOT5
        txa
        and #$1F
        ora #$A0
        sta GP+1
        clc
        rts
@out:   sec
        rts
slot:   .byte 0                         ; what was at $A000
keep5:  lda SLOT5
        sta slot
        rts
back5:  lda slot
        sta SLOT5
        rts
ready:  lda on                          ; no picture yet: it comes by itself
        bne keep5
        ldx #9
@a:     lda G0,x
        pha
        dex
        bpl @a
        jsr g_graph
        ldx #0
@b:     pla
        sta G0,x
        inx
        cpx #10
        bne @b
        bra keep5
g_plot: jsr ready
        jsr dot
        bcs back5
        lda G2
        sta (GP)
        bra back5
g_dot:  jsr ready                       ; its colour; outside: 0
        ldx #0
        jsr dot
        lda #0
        ldx #0
        bcs @a
        lda (GP)
@a:     pha
        jsr back5
        pla
        rts

; a line from G0, G1 to G2, G3.  Where all of it is inside, GP goes along with it
long_:  .word 0                         ; steps in the direction in which there are more
short_: .word 0
sum:    .word 0
left:   .word 0                         ; steps still to go
steps:  .byte 0                         ; $80: x has more of them
xway:   .byte 0                         ; $80: to the left, up
yway:   .byte 0
fast:   .byte 0
g_draw: jsr ready
        jsr dot
        ror fast                        ; $80: it begins outside
        ldx #0                          ; how far, and which way
        jsr @far
        sta long_
        sty long_+1
        lda W
        sta xway
        ldx #2
        jsr @far
        sta short_
        sty short_+1
        lda W
        sta yway
        lda G2+1                        ; does it end outside?
        lsr
        bne @slow
        bcc @y
        lda G2
        cmp #64
        bcs @slow
@y:     lda G3+1
        bne @slow
        lda G3
        cmp #240
        bcc @known
@slow:  lda #$80
        tsb fast
@known: lda #$80
        sta steps
        lda long_
        cmp short_
        lda long_+1
        sbc short_+1
        bcs @wide
        stz steps
        ldx #1
@x:     lda long_,x
        ldy short_,x
        sta short_,x
        tya
        sta long_,x
        dex
        bpl @x
@wide:  lda long_
        sta left
        ldx long_+1
        stx left+1
        cpx #>1200                      ; (so far outside that nobody waits for it)
        bcs @end
        txa
        lsr
        sta sum+1
        lda long_
        ror
        sta sum
@next:  bit fast
        bpl @put
        jsr dot
        bcs @skip
@put:   lda G4
        sta (GP)
@skip:  lda left
        bne @go
        lda left+1
        beq @end
        dec left+1
@go:    dec left
        sec
        lda sum
        sbc short_
        sta sum
        lda sum+1
        sbc short_+1
        sta sum+1
        bcs @one
        lda sum                         ; both ways
        adc long_
        sta sum
        lda sum+1
        adc long_+1
        sta sum+1
        jsr movex
        jsr movey
        bra @next
@one:   bit steps
        bpl @down
        jsr movex
        bra @next
@down:  jsr movey
        bra @next
@end:   jmp back5
@far:   stz W                           ; |to - from| in AY; W: $80 when it is backwards
        sec
        lda G2,x
        sbc G0,x
        pha
        lda G2+1,x
        sbc G0+1,x
        bpl @f
        tay
        lda #$80
        sta W
        pla
        eor #$FF
        clc
        adc #1
        pha
        tya
        eor #$FF
        adc #0
@f:     tay
        pla
        rts
movex:  bit xway
        bmi @l
        inc G0
        bne @a
        inc G0+1
@a:     inc GP
        bne @r
        inc GP+1
        lda GP+1
        cmp #$C0
        bcc @r
        lda #$A0
        sta GP+1
        inc SLOT5
@r:     rts
@l:     lda G0
        bne @b
        dec G0+1
@b:     dec G0
        lda GP
        bne @c
        dec GP+1
        lda GP+1
        cmp #$A0
        bcs @c
        lda #$BF
        sta GP+1
        dec SLOT5
@c:     dec GP
        rts
movey:  bit yway
        bmi @u
        inc G1
        bne @a
        inc G1+1
@a:     clc
        lda GP
        adc #<320
        sta GP
        lda GP+1
        adc #>320
        cmp #$C0
        bcc @s
        sbc #$20
        inc SLOT5
@s:     sta GP+1
        rts
@u:     lda G1
        bne @b
        dec G1+1
@b:     dec G1
        sec
        lda GP
        sbc #<320
        sta GP
        lda GP+1
        sbc #>320
        cmp #$A0
        bcs @t
        adc #$20
        dec SLOT5
@t:     sta GP+1
        rts

; a circle around G0, G1 of radius G2, colour G3
cx:     .word 0
cy:     .word 0
px:     .word 0
py:     .word 0
g_circle: jsr ready
        lda G2+1
        bne @end                        ; (below zero, or larger than the picture)
        ldx #3
@a:     lda G0,x
        sta cx,x
        dex
        bpl @a
        stz px
        stz px+1
        lda G2
        sta py
        stz py+1
        sta sum                         ; the sum begins as radius / 2
        lsr sum
        stz sum+1
@loop:  jsr eight
        lda px
        cmp py
        bcs @end
        inc px
        sec                             ; sum -= x; below zero: y -= 1, sum += y
        lda sum
        sbc px
        sta sum
        lda sum+1
        sbc #0
        sta sum+1
        bpl @loop
        dec py
        clc
        lda sum
        adc py
        sta sum
        lda sum+1
        adc #0
        sta sum+1
        bra @loop
@end:   jmp back5
eight:  jsr four
        ldx px
        ldy py
        sty px
        stx py
        jsr four
        ldx px
        ldy py
        sty px
        stx py
        rts
four:   ldx #3
@a:     stx left
        lda cx                          ; x + or - px
        sta G0
        lda cx+1
        sta G0+1
        lda cy
        sta G1
        lda cy+1
        sta G1+1
        ldy #0
        lda left
        lsr
        php
        ldx px
        jsr @some
        plp
        lda left
        lsr
        lsr
        ldy #2
        ldx py
        jsr @some
        jsr dot
        bcs @no
        lda G3
        sta (GP)
@no:    ldx left
        dex
        bpl @a
        rts
@some:  stx W                           ; carry: take W from it, else add it
        bcs @m
        lda G0,y
        adc W
        sta G0,y
        lda G0+1,y
        adc #0
        sta G0+1,y
        rts
@m:     lda G0,y
        sbc W
        sta G0,y
        lda G0+1,y
        sbc #0
        sta G0+1,y
        rts

; a full rectangle from G0, G1 to G2, G3 in colour G4
g_clear: jsr keep5
        ldx #PICTURE
@a:     stx SLOT5
        stz GP
        lda #$A0
        sta GP+1
        ldy #0
        ldx #32
        lda #0
@b:     sta (GP),y
        iny
        bne @b
        inc GP+1
        dex
        bne @b
        ldx SLOT5
        inx
        cpx #PICTURE+10
        bne @a
        jmp back5
g_box:  jsr ready
        ldx #0                          ; the smaller first; then what is outside is cut off
        jsr @order
        ldx #2
        jsr @order
        lda G2+1
        bmi @none
        lda G3+1
        bmi @none
        lda G0+1
        bpl @a
        stz G0
        stz G0+1
@a:     lda G1+1
        bpl @b
        stz G1
        stz G1+1
@b:     lda G2                          ; at most 319, 239
        cmp #<320
        lda G2+1
        sbc #>320
        bcc @c
        lda #<319
        sta G2
        lda #>319
        sta G2+1
@c:     lda G3+1
        bne @d
        lda G3
        cmp #240
        bcc @e
@d:     lda #239
        sta G3
@e:     sec
        lda G2
        sbc G0
        sta long_
        lda G2+1
        sbc G0+1
        sta long_+1
        bcc @none
@row:   lda G3
        cmp G1
        bcc @none
        jsr dot
        bcs @none
        lda long_
        sta left
        lda long_+1
        sta left+1
@line:  sec                             ; how many as far as the end of the block, or of these 256
        lda #0
        sbc GP
        tax                             ; (0: 256)
        dex                             ; X + 1 of them
        lda left+1
        bne @many
        cpx left
        bcc @many
        ldx left
@many:  txa
        tay
        beq @z
        lda G4
@f:     sta (GP),y
        dey
        bne @f
@z:     lda G4
        sta (GP)
        txa
        sec
        adc GP
        sta GP
        bcc @g
        inc GP+1
        lda GP+1
        cmp #$C0
        bcc @g
        lda #$A0
        sta GP+1
        inc SLOT5
@g:     stx W
        clc                             ; left -= X + 1
        lda left
        sbc W
        sta left
        lda left+1
        sbc #0
        sta left+1
        bcs @line
        inc G1
        bra @row
@none:  jmp back5
@order: sec                             ; (both have a sign)
        lda G2,x
        sbc G0,x
        lda G2+1,x
        sbc G0+1,x
        bvc @o
        eor #$80
@o:     bpl @r
        ldy #2
@p:     lda G0,x
        pha
        lda G2,x
        sta G0,x
        pla
        sta G2,x
        inx
        dey
        bne @p
@r:     rts

; ---- sprites ----
; the shapes in the file named STRBUF, as SuperBASIC and Deluxe Paint have them:  $11;  of each its size, its table of colours, its dots;  $80
g_load: ldx #0
        jsr ready
        stz images
        lda #0
        ldy #F_KOPEN
        jsr far
        bcc @a
        lda #$01
        jsr ioerror
        jmp back5
@a:     lda #SHAPES
        sta SLOT5
        stz GP
        lda #$A0
        sta GP+1
@some:  ldy #F_KREAD
        jsr far
        bcs @shut
        tax
        beq @shut
        ldy #0
@b:     iny
        lda STRBUF,y
        sta (GP)
        inc GP
        bne @c
        inc GP+1
        lda GP+1
        cmp #$C0
        bcc @c
        lda #$A0
        sta GP+1
        inc SLOT5
        lda SLOT5
        cmp #SHAPES+SHAPES_N
        beq @shut
@c:     dex
        bne @b
        bra @some
@shut:  ldy #F_KSHUT
        jsr far
        lda #1                          ; where are they?  G0: an image
        sta G0
        stz G0+1
        ldx #0
@each:  jsr @peek
        cmp #4
        bcs @done
        sta isize,x
        clc
        lda G0
        adc #2
        sta G0
        sta ilow,x
        lda G0+1
        adc #0
        sta G0+1
        sta ihigh,x
        ldy isize,x
        clc
        lda G0
        adc @l,y
        sta G0
        lda G0+1
        adc @h,y
        sta G0+1
        cmp #>(SHAPES_N*8192)
        bcs @full
        inx
        cpx #MOSTI
        bne @each
@done:
@full:  stx images
        jmp back5
@l:     .byte <64,<256,<576,<1024
@h:     .byte >64,>256,>576,>1024
@peek:  lda G0+1
        lsr
        lsr
        lsr
        lsr
        lsr
        clc
        adc #SHAPES
        sta SLOT5
        lda G0
        sta GP
        lda G0+1
        and #$1F
        ora #$A0
        sta GP+1
        lda (GP)
        rts
where_: lda G0                          ; GP: the registers of sprite G0 (0 to 63)
        and #63
        stz GP+1
        asl
        asl
        asl
        rol GP+1
        sta GP
        lda GP+1                        ; (the carry is clear)
        adc #$D9
        sta GP+1
        stz IOPAGE
        rts
; sprite G0 shows image G1 with its upper left corner at G2, G3
g_sprite: lda on
        bne @a
        jsr ready
        jsr back5
@a:     jsr where_
        ldx G1
        cpx images
        bcs @none
        lda G1+1
        bne @none
        ldy #1
        lda ilow,x
        sta (GP),y
        iny
        clc
        lda ihigh,x
        adc #$40                        ; block 26 is $034000
        sta (GP),y
        iny
        lda #3
        adc #0
        sta (GP),y
        iny
        clc
        lda G2
        adc #32
        sta (GP),y
        iny
        lda G2+1
        adc #0
        sta (GP),y
        iny
        clc
        lda G3
        adc #32
        sta (GP),y
        iny
        lda G3+1
        adc #0
        sta (GP),y
        lda isize,x
        eor #3
        asl
        asl
        asl
        asl
        asl
        ora #3                          ; table 1, shown
        sta (GP)
        rts
@none:  lda #0
        sta (GP)
        rts
g_hide: jsr where_
        lda #0
        sta (GP)
        rts

; ---- sound ----
g_sound: stz IOPAGE                     ; G0 vibrations a second
        lda G0+1
        bne @a
        lda G0
        cmp #110
        bcc @low
@a:     lda G0                          ; 111860 / G0
        sta DIVD
        lda G0+1
        sta DIVD+1
        lda #<55930
        sta DIVN
        lda #>55930
        sta DIVN+1
        lda REST
        asl
        tax
        lda REST+1
        rol
        cpx G0
        sbc G0+1
        lda QUOT
        rol
        tax
        lda QUOT+1
        rol
        bra @put
@low:   ldx #$FF
        lda #3
@put:   sta W
        txa
        and #15
        ora #$80
        sta $D608
        txa
        lsr W
        ror
        lsr W
        ror
        lsr
        lsr
        sta $D608
        lda #$92
        sta $D608
        rts

; ---- what is pressed ----
g_joy:  stz IOPAGE                      ; joystick G0, 1 or 2:  1 up, 2 down, 4 left, 8 right, 16 and 32 the buttons
        ldx $DC01
        lda G0
        lsr
        bcs @a
        ldx $DC00
@a:     txa
        eor #$FF
        and #$3F
        ldx #0
        rts
g_key:  jsr p_poll                      ; is the key G0 down?
        ldx #HELD_N-1
        lda G0
@a:     cmp held,x
        beq @yes
        dex
        bpl @a
        lda #0
        ldx #0
        rts
@yes:   lda #1
        ldx #0
        rts
g_frame: lda #$80                       ; the next picture of the screen, 60 a second
        sta $F3
        jsr TIMER
        cmp @was
        bne @new
        jsr YIELD
        jsr p_poll
        bit STOPPED
        bpl g_frame
        jmp stop
@new:   sta @was
        rts
@was:   .byte 0
gfx_end:
