; farfiles.s: files, the part that keeps them; it lies in the block of far.s.  Files up to 128 KB, in blocks from a common store.
MOSTF   = 8
FQ      = $70                   ; a byte of a file, seen at $A000
FI      = $72                   ; how many bytes are done, and how many were when the piece began
FJ      = $73
BLOCKS_N = 17
fstate: .res MOSTF+1            ; 0: free;  1: may be read;  2: may be written;  $40: a text;  $80: changed
frecl:  .res MOSTF+1
frech:  .res MOSTF+1
fp0:    .res MOSTF+1            ; where it is read or written next
fp1:    .res MOSTF+1
fp2:    .res MOSTF+1
fs0:    .res MOSTF+1            ; how long it is
fs1:    .res MOSTF+1
fs2:    .res MOSTF+1
fblock_: .res MOSTF*16          ; its blocks, 0 for none yet
fnames: .res MOSTF*65           ; its name
FOLDER: .res 66                 ; where names without a / at the beginning are; with a / at its end
OLDNAME: .res 66
store:  .byte 46,31,30,29,28,27,26,25,24,23,22,21,20,19,18,17,16        ; blocks that a running program does not use otherwise
stored: .res BLOCKS_N           ; 1: taken
touched: .byte 0                ; 1: one of 16 to 31 was in use since the program began
        .export STREAM,touched,FOLDER,OLDNAME,store,stored

x_begin: lda rt_far_pic
        sta touched
        ldx #MOSTF                     ; a program begins: nothing is open
@a:     stz fstate,x
        dex
        bpl @a
        ldx #BLOCKS_N-1
@b:     stz stored,x
        dex
        bpl @b
        ldx #BLOCKS_N
        ldy rt_far_pic                  ; what has code in it is taken, from 16 on
@c:     dex
        dey
        bmi @r
        lda #1
        sta stored,x
        bra @c
@r:     rts

; ---- the bytes of the file FNUM ----
; X: the file.  Its next byte to FQ, seen at $A000; carry: there is no room for it.  Y stays.
where5: phy
        lda fp0,x
        sta FQ
        lda fp1,x
        and #$1F
        ora #$A0
        sta FQ+1
        lda fp1,x
        lsr
        lsr
        lsr
        lsr
        lsr
        sta W
        lda fp2,x
        cmp #2
        bcs @full
        asl
        asl
        asl
        ora W
        sta W
        txa
        dec a
        asl
        asl
        asl
        asl
        ora W
        tay
        lda fblock_,y
        bne @have
        phx
        ldx #0
@look:  lda stored,x
        beq @new
        inx
        cpx #BLOCKS_N
        bne @look
        plx
@full:  ply
        sec
        rts
@new:   inc stored,x
        cpx #0
        beq @n46
        lda #1
        sta touched
@n46:   lda store,x
        sta fblock_,y
        plx
@have:  sta SLOT5
        ply
        clc
        rts
; FI - FJ bytes further
onward: ldx FNUM
        sec
        lda FI
        sbc FJ
        clc
        adc fp0,x
        sta fp0,x
        bcc @a
        inc fp1,x
        bne @a
        inc fp2,x
@a:     lda FI
        sta FJ
        rts
; carry: the place is at the end or behind it.  X: the file
atend:  lda fp0,x
        cmp fs0,x
        lda fp1,x
        sbc fs1,x
        lda fp2,x
        sbc fs2,x
        rts
; FMANY bytes from STRBUF + 1 into the file
putall: stz FI
        stz FJ
        lda FMANY
        beq @r
@piece: ldx FNUM
        jsr where5
        bcs @full
        ldy FI
@b:     lda STRBUF+1,y
        sta (FQ)
        iny
        inc FQ
        bne @c
        inc FQ+1
        lda FQ+1
        cmp #$C0
        beq @next
@c:     cpy FMANY
        bne @b
        sty FI
        jsr onward
@end:   jsr atend
        bcc @r
        lda fp0,x
        sta fs0,x
        lda fp1,x
        sta fs1,x
        lda fp2,x
        sta fs2,x
@r:     clc
        rts
@next:  sty FI
        jsr onward
        lda FI
        cmp FMANY
        bne @piece
        bra @end
@full:  jsr @end
        sec
        rts
; at most FMANY bytes from the file to STRBUF + 1;  A: how many
getall: ldx FNUM
        sec
        lda fs0,x
        sbc fp0,x
        tay
        lda fs1,x
        sbc fp1,x
        sta W
        lda fs2,x
        sbc fp2,x
        bcc @none
        ora W
        bne @much
        cpy FMANY
        bcs @much
        sty FMANY
@much:  stz FI
        stz FJ
        lda FMANY
        beq @none
@piece: ldx FNUM
        jsr where5
        ldy FI
@b:     lda (FQ)
        sta STRBUF+1,y
        iny
        inc FQ
        bne @c
        inc FQ+1
        lda FQ+1
        cmp #$C0
        beq @next
@c:     cpy FMANY
        bne @b
        sty FI
        jsr onward
        bra @end
@next:  sty FI
        jsr onward
        lda FI
        cmp FMANY
        bne @piece
@end:   lda FMANY
        rts
@none:  lda #0
        rts
; the next letter of a text, which stays the next one;  carry: there is none
peek:   ldx FNUM
        jsr atend
        bcs @r
        jsr where5
        lda (FQ)
        cmp #26
        beq @r                          ; (the carry is set)
        clc
@r:     rts
skip1:  ldx FNUM
        inc fp0,x
        bne @r
        inc fp1,x
        bne @r
        inc fp2,x
@r:     rts

; ---- what the program asks for.  Who maps something at $A000 puts it back ----
x_put:  ldx FNUM
        lda fstate,x
        and #2
        bne @a
        lda #$03
        jmp ioerror
@a:     lda FMANY
        beq @r
        lda SLOT5
        pha
        ldx FNUM
        lda fstate,x
        ora #$80
        sta fstate,x
        jsr putall
        bcc @b
        lda #$F2
        jsr ioerror
@b:     pla
        sta SLOT5
@r:     rts
mayread: ldx FNUM                       ; does not come back when it may not be read
        lda fstate,x
        and #1
        bne @r
        pla
        pla
        lda #$02
        jsr ioerror
        lda #0
@r:     rts
x_get:  jsr mayread
        lda SLOT5
        pha
        jsr getall
        ply
        sty SLOT5
        rts
x_eof:  ldx FNUM
        lda SLOT5
        pha
        lda fstate,x
        and #$40
        beq @b
        jsr peek
        bra @c
@b:     jsr atend
@c:     lda #0
        rol
        ldx #0
        ply
        sty SLOT5
        rts
x_eoln: lda SLOT5
        pha
        jsr peek
        bcs @c
        cmp #13
        beq @c                          ; (the carry is set)
        cmp #10
        beq @c
        clc
@c:     lda #0
        rol
        ldx #0
        ply
        sty SLOT5
        rts
x_skip: jsr mayread                     ; over the rest of the line and its end
        lda SLOT5
        pha
@a:     jsr peek
        bcs @r
        pha
        jsr skip1
        pla
        cmp #10
        beq @r
        cmp #13
        bne @a
        jsr peek
        bcs @r
        cmp #10
        bne @r
        jsr skip1
@r:     pla
        sta SLOT5
        rts
x_char: jsr mayread                     ; the next letter, 26 at the end
        lda SLOT5
        pha
        jsr peek
        bcc @a
        lda #26
        bra @b
@a:     pha
        jsr skip1
        pla
@b:     ply
        sty SLOT5
        rts
x_word: jsr mayread                     ; the next word, over the ends of lines too
        lda SLOT5
        pha
        stz STRBUF
@a:     jsr peek
        bcs @e
        cmp #33
        bcs @w
        jsr skip1
        bra @a
@w:     ldy STRBUF
        iny
        beq @e
        sty STRBUF
        sta STRBUF,y
        jsr skip1
        jsr peek
        bcs @e
        cmp #33
        bcs @w
@e:     pla
        sta SLOT5
        lda STRBUF
        rts
x_line: jsr mayread                     ; at most L letters of the rest of the line
        lda SLOT5
        pha
        stz STRBUF
@a:     ldy STRBUF
        cpy L
        bcs @e
        jsr peek
        bcs @e
        cmp #13
        beq @e
        cmp #10
        beq @e
        ldy STRBUF
        iny
        sty STRBUF
        sta STRBUF,y
        jsr skip1
        bra @a
@e:     pla
        sta SLOT5
        lda STRBUF
        rts

x_seek: sta MULA                        ; to record AX
        stx MULA+1
        ldy FNUM
        lda frecl,y
        sta MULB
        lda frech,y
        sta MULB+1
        cpx #$80                        ; (below zero)
        bcs @bad
        lda fs0,y
        cmp PROD
        lda fs1,y
        sbc PROD+1
        lda fs2,y
        sbc PROD+2
        bcc @bad
        lda PROD+3
        bne @bad
        lda PROD
        sta fp0,y
        lda PROD+1
        sta fp1,y
        lda PROD+2
        sta fp2,y
        rts
@bad:   lda #$91
        jmp ioerror
x_pos:  ldx FNUM
        lda fp0,x
        sta L
        lda fp1,x
        sta L+1
        lda fp2,x
        bra records
x_size: ldx FNUM
        lda fs0,x
        sta L
        lda fs1,x
        sta L+1
        lda fs2,x
; A and L: so many bytes; AX: so many records, a part of one counts too
records: sta W2
        clc                             ; + record - 1
        lda L
        adc frecl,x
        sta L
        lda L+1
        adc frech,x
        sta L+1
        bcc @a
        inc W2
@a:     lda L
        bne @b
        lda L+1
        bne @c
        dec W2
@c:     dec L+1
@b:     dec L
        stz W                           ; divided, bit by bit
        stz W+1
        ldy #24
@d:     asl L
        rol L+1
        rol W2
        rol W
        rol W+1
        sec
        lda W
        sbc frecl,x
        pha
        lda W+1
        sbc frech,x
        bcc @no
        sta W+1
        pla
        sta W
        inc L
        bra @n
@no:    pla
@n:     dey
        bne @d
        lda L
        ldx L+1
        rts
x_left: sta FI                          ; of AX records of 128 bytes, how many are there still?
        stx FI+1
        ldx FNUM
        sec
        lda fs0,x
        sbc fp0,x
        pha
        lda fs1,x
        sbc fp1,x
        tay
        lda fs2,x
        sbc fp2,x
        sta W2
        pla                             ; + 127, / 128
        clc
        adc #127
        bcc @a
        iny
        bne @a
        inc W2
@a:     asl
        tya
        rol
        tay
        lda W2
        rol
        tax
        tya
        cpx FI+1
        bcc @r
        bne @want
        cmp FI
        bcc @r
@want:  lda FI
        ldx FI+1
@r:     rts

; ---- opening and closing ----
nameat: ldx FNUM                        ; P2: where the name of the file is
        lda #<(fnames-65)
        ldy #>(fnames-65)
@a:     clc
        adc #65
        bcc @b
        iny
@b:     dex
        bne @a
        sta P2
        sty P2+1
        rts
named:  jsr nameat                      ; its name to STRBUF
        lda (P2)
        tay
@a:     lda (P2),y
        sta STRBUF,y
        dey
        bpl @a
        rts
x_open: ldx #1                          ; the name in STRBUF; FMODE, FREC.  A: the number it gets, 0: none
@a:     lda fstate,x
        beq @b
        inx
        cpx #MOSTF+1
        bne @a
        lda #$F3
        jsr ioerror
        lda #0
        rts
@b:     stx FNUM
        jsr nameat
        ldy STRBUF
@n:     lda STRBUF,y
        sta (P2),y
        dey
        bpl @n
        ldx FNUM
        stz fp0,x
        stz fp1,x
        stz fp2,x
        stz fs0,x
        stz fs1,x
        stz fs2,x
        lda FREC
        sta frecl,x
        lda FREC+1
        sta frech,x
        txa
        asl
        asl
        asl
        asl
        tax
        ldy #16
@z:     dex
        stz fblock_,x
        dey
        bne @z
        lda SLOT5
        pha
        lda FMODE
        cmp #1
        beq @new
        lda #0
        jsr p_fopen
        bcs @none
@load:  jsr p_fread
        bcs @broken
        cmp #0
        beq @loaded
        sta FMANY
        jsr putall
        bcc @load
        jsr p_fclose
        lda #$F2
        bra @fail
@broken: jsr p_fclose
        lda #$F0
@fail:  ldx FNUM
        pha
        jsr free
        pla
        bra @bad
@none:  lda FMODE
        cmp #2
        beq @new                        ; (append makes one that is not there)
        lda #$01
@bad:   jsr ioerror
        pla
        sta SLOT5
        lda #0
        rts
@loaded: jsr p_fclose
        ldx FNUM
        lda FMODE
        bne @state                      ; append: go on at the end
        stz fp0,x
        stz fp1,x
        stz fp2,x
        bra @state
@new:   lda #1                          ; it is made at once: so one learns whether it can be
        jsr p_fopen
        lda #$F1
        bcs @bad
        jsr p_fclose
@state: ldx FNUM
        lda FREC
        ora FREC+1
        beq @text
        lda #3
        bra @s
@text:  inc frecl,x
        lda FMODE
        beq @in
        lda #$42
        bra @s
@in:    lda #$41
@s:     sta fstate,x
        pla
        sta SLOT5
        lda FNUM
        rts
free:   txa                             ; the blocks of file X are for others again
        asl
        asl
        asl
        asl
        tax
        ldy #16
@a:     phy
        dex
        lda fblock_,x
        beq @n
        stz fblock_,x
        ldy #BLOCKS_N
@b:     dey
        cmp store,y
        bne @b
        lda #0
        sta stored,y
@n:     ply
        dey
        bne @a
        rts
x_close: jsr x_flush
        ldx FNUM
        stz fstate,x
        bra free
x_flush: ldx FNUM
        lda fstate,x
        bpl @r
        and #$7F
        sta fstate,x
        lda fp0,x                       ; from the beginning on; then the place is as before
        pha
        lda fp1,x
        pha
        lda fp2,x
        pha
        stz fp0,x
        stz fp1,x
        stz fp2,x
        lda SLOT5
        pha
        jsr named
        lda #1
        jsr p_fopen
        bcs @no
@a:     lda #240
        sta FMANY
        jsr getall
        cmp #0
        beq @end
        jsr p_fwrite
        bcc @a
        jsr p_fclose
@no:    lda #$F0
        jsr ioerror
        bra @back
@end:   jsr p_fclose
@back:  pla
        sta SLOT5
        ldx FNUM
        pla
        sta fp2,x
        pla
        sta fp1,x
        pla
        sta fp0,x
@r:     rts
x_all:  lda #MOSTF                      ; all that are open still
@a:     sta FNUM
        tax
        lda fstate,x
        beq @b
        jsr x_close
@b:     lda FNUM
        dec a
        bne @a
        rts
x_erase: jsr p_fdelete
        bcc oldr
notthere: lda #$01
        jmp ioerror
x_oldname: ldy STRBUF
@a:     lda STRBUF,y
        sta OLDNAME,y
        dey
        bpl @a
oldr:   rts
x_rename: jsr p_frename
        bcs notthere
        rts

; for the compiler: the text in STRBUF as a real, to k_par + 1 and on;  k_par 0: it is one.  It has something else in the zero page.
x_kreal: jsr keepz
        lda #<STRBUF
        sta P3
        lda #>STRBUF
        sta P3+1
        jsr x_toreal
        sta k_par
        lda #<k_par+1
        ldx #>k_par
        jsr fst
backz:  ldx #$6F
@b:     lda SAFE2,x
        sta $10,x
        dex
        bpl @b
        rts
keepz:  ldx #$6F
@a:     lda $10,x
        sta SAFE2,x
        dex
        bpl @a
        rts
; for the compiler too: the file with the name in STRBUF goes behind the program's text, whose end is looked for from k_par (block, address) on.
; Then these say where the file begins; block 0: it is not there, or too long.
x_include: jsr keepz
        jsr ours
        lda SLOT5
        pha
        lda k_par
        sta SLOT5
        sta W2
        lda k_par+1
        sta FQ
        lda k_par+2
        sta FQ+1
        lda k_par+3                     ; so far it may go
        sta most
        stz k_par
@end:   lda (FQ)
        beq @found
        jsr @next
        bcc @end
        bra @no
@found: jsr @next
        bcs @no
        lda W2
        pha
        lda FQ
        pha
        lda FQ+1
        pha
        lda #0
        jsr p_fopen
        bcs @none
@some:  jsr p_fread
        bcs @bad
        tax
        beq @all
        ldy #0
@b:     iny
        lda STRBUF,y
        sta (FQ)
        jsr @next
        bcs @bad
        dex
        bne @b
        bra @some
@bad:   jsr p_fclose
@none:  pla
        pla
        pla
        bra @no
@all:   lda #0
        sta (FQ)
        jsr p_fclose
        lda W2                          ; so far it went
        sta k_par+3
        pla
        sta k_par+2
        pla
        sta k_par+1
        pla
        sta k_par
@no:    pla
        sta SLOT5
        jsr theirs
        jmp backz
@next:  inc FQ                          ; carry: the 64 KB are full
        bne @n
        inc FQ+1
        lda FQ+1
        cmp #$C0
        bne @n
        lda #$A0
        sta FQ+1
        lda W2
        cmp most
        bcs @r
        inc a
        sta W2
        sta SLOT5
@n:     clc
@r:     rts
; the kernel's answers come to us, and again to who had them
ours:   lda $F0
        sta kernel
        lda $F1
        sta kernel+1
        lda #<k_event
        sta $F0
        lda #>k_event
        sta $F1
        rts
theirs: lda kernel
        sta $F0
        lda kernel+1
        sta $F1
        rts
kernel: .word 0
most:   .byte 0

; ---- a program on the card that starts by itself ----
; The compiled program and all that it needs, as the K2's own loader wants it, into the file STRBUF:  Z;  of each piece where it goes, how long it
; is (three bytes each), itself;  at the end where to begin, and 0.
x_save: jsr ours
        lda SLOT5
        pha
        lda k_home
        pha
        lda #5
        sta k_home
        jsr p_folders
        lda #1
        jsr p_fopen
        bcs @no
        stz FI
        stz BAD
        lda #'Z'
        jsr out1
        lda #<(low_end-$280)            ; what is always there
        sta L
        lda #>(low_end-$280)
        sta L+1
        ldx #0
        lda #$02
        ldy #$80
        jsr @piece0
        ldx #12                         ; and its other blocks
@q:     lda @rest,x
        sta L
        lda @rest+1,x
        sta L+1
        ldy @rest+3,x
        phx
        lda @rest+2,x
        tax
        jsr @piece
        plx
        dex
        dex
        dex
        dex
        bpl @q
        sec                             ; the program
        lda rt_codeend
        sta L
        lda rt_codeend+1
        sbc #>CODE
        sta L+1
        ldx #RUNS_IN
        ldy #0
        jsr @piece
        ldx rt_far_low                  ; its units
@f:     cpx #38
        bcs @g
        jsr @block
        bra @f
@g:     ldx #16
@h:     txa
        sec
        sbc #16
        cmp rt_far_pic
        bcs @i
        jsr @block
        bra @h
@i:     lda #<boot
        jsr out1
        lda #>boot
        jsr out1
        ldx #4
@z:     lda #0
        jsr out1
        dex
        bne @z
        jsr flush
        jsr p_fclose
        lda BAD
        beq @well
@no:    lda #$F1
        jsr ioerror
@well:  pla
        sta k_home
        pla
        sta SLOT5
        jmp theirs
@block: phx
        stz L
        lda #$20
        sta L+1
        ldy #0
        jsr @piece
        plx
        inx
        rts
@rest:  .word far_end-$2000
        .byte FARS,0
        .word gfx_end-$3000
        .byte G_BLOCK,$10
        .word long_end-$3700
        .byte L_BLOCK,$17
        .word heap_end-$2000
        .byte H_BLOCK,0
; L bytes of block X, from Y * 256 in it on
@piece: stz FQ
        stx SLOT5
        tya
        ora #$A0
        sta FQ+1
        lda #0                          ; X * 8192 + Y * 256
        jsr out1
        txa
        and #7
        asl
        asl
        asl
        asl
        asl
        sty W
        ora W
        jsr out1
        txa
        lsr
        lsr
        lsr
        bra @len
@piece0: sty FQ                         ; the same from AY, which is in sight
        sta FQ+1
        pha
        tya
        jsr out1
        pla
        jsr out1
        lda #0
@len:   jsr out1
        lda L
        jsr out1
        lda L+1
        jsr out1
        lda #0
        jsr out1
@b:     lda L
        ora L+1
        beq @r
        lda (FQ)
        jsr out1
        inc FQ
        bne @c
        inc FQ+1
        lda FQ+1
        cmp #$C0
        bne @c
        lda #$A0
        sta FQ+1
        inc SLOT5
@c:     lda L
        bne @d
        dec L+1
@d:     dec L
        bra @b
@r:     rts
out1:   phx                             ; one byte; X and Y stay
        ldx FI
        sta HEAD,x
        inc FI
        cpx #239
        bne @a
        phy
        jsr flush
        ply
@a:     plx
        rts
flush:  ldx FI                          ; (by a place of its own: STRBUF itself is written too)
        beq @r
        stx FJ
@a:     lda HEAD-1,x
        sta STRBUF,x
        dex
        bne @a
        lda FJ
        jsr p_fwrite
        bcc @b
        inc BAD
@b:     stz FI
@r:     rts
BAD:    .byte 0
HEAD:   .res 240
; the screen for it, before and after
x_boot: cli
        stz IOPAGE
        lda #1
        sta $D000
        lda #4
        sta $D001
        stz $D004
        stz CURSOR
        rts
x_after: lda #<k_event
        sta $F0
        lda #>k_event
        sta $F1
        lda rt_error_code
        beq @key
        cmp #$C0                        ; it was stopped
        beq @leave
        pha
        ldx #1
        stx k_column
        lda wlast
        sta k_row
        dex
@a:     lda @text,x
        beq @n
        phx
        jsr p_putc
        plx
        inx
        bra @a
@n:     pla
        pha
        lsr
        lsr
        lsr
        lsr
        jsr @hex
        pla
        and #15
        jsr @hex
@key:   stz STOPPED
        stz key_in
        stz key_out
@k:     jsr YIELD
        jsr p_poll
        lda key_in
        bne @leave
        bit STOPPED
        bpl @k
@leave: ldx #0                          ; no sprites, no picture
        stz IOPAGE
@s:     stz $D900,x
        stz $DA00,x
        txa
        clc
        adc #8
        tax
        bne @s
        stz $D100
@up:    jsr YIELD                       ; the key must be up, or what starts next gets it too
        jsr p_poll
        ldx #HELD_N-1
        lda #0
@h:     ora held,x
        dex
        bpl @h
        tax
        bne @up
        sei                             ; to what the K2 starts with
        stz $D001
        lda #$B3
        sta $00
        lda #$7F
        sta $0F
        jmp ($FFFC)
@hex:   cmp #10
        bcc @d
        adc #6
@d:     adc #'0'
        jmp p_putc
@text:  .byte "Error ",0
SAFE2:  .res 112
SAFE:   .res 256                        ; k2.s keeps here what the shell, or who else called, had in the zero page
SAFE1:  .res 256                        ; and on the stack

; ---- the screen ----
x_screen: stz IOPAGE                    ; as a program finds it
        ldx #HELD_N-1
@h:     stz held,x
        dex
        bpl @h
        lda #LEFT
        sta wleft
        lda #ABOVE
        sta wtop
        lda #COLS
        sta wcols
        lda #ROWS
        sta wrows
        dec a
        sta wlast
        lda #$F0
        sta attr
        ldx #63                         ; the 16 colours, for letters and for their ground
@a:     lda colour16,x
        sta $D800,x
        sta $D840,x
        dex
        bpl @a
        ldx #2                          ; what lies behind all is black too
@b:     lda colour16,x
        sta $D00D,x
        dex
        bpl @b
        lda #2                          ; the outer lines too
        sta IOPAGE
        lda #' '
        jsr @all
        inc IOPAGE
        lda attr
        jsr @all
        stz IOPAGE
        rts
@all:   ldx #0
@c:     sta $C000,x
        sta $C100,x
        sta $C200,x
        sta $C300,x
        sta $C400,x
        sta $C500,x
        sta $C600,x
        sta $C700,x
        sta $C800,x
        sta $C860,x
        inx
        bne @c
        rts
colour16: .byte $20,$18,$10,$FF,$C0,$30,$20,$FF,$30,$A0,$20,$FF,$C0,$A0,$20,$FF   ; as in gfx.s
        .byte $30,$28,$C0,$FF,$B0,$30,$B0,$FF,$20,$68,$B0,$FF,$C8,$C0,$B8,$FF
        .byte $80,$78,$70,$FF,$FF,$78,$58,$FF,$60,$E8,$58,$FF,$FF,$E8,$58,$FF
        .byte $68,$60,$FF,$FF,$F0,$70,$FF,$FF,$50,$E0,$FF,$FF,$FF,$FF,$FF,$FF
x_textcolor: lda attr
        and #$0F
        sta attr
        lda G0
        asl
        asl
        asl
        asl
        tsb attr
        rts
x_ground: lda attr
        and #$F0
        sta attr
        lda G0
        and #$0F
        tsb attr
        rts
; window(x1, y1, x2, y2): from 1, within the whole
x_window: ldx G0
        beq @no
        ldy G2
        cpy #COLS+1
        bcs @no
        lda G1
        beq @no
        lda G3
        cmp #ROWS+1
        bcs @no
        dex
        dec G1
        sec
        tya
        stx W
        sbc W
        beq @no
        bcc @no
        sta W2
        lda G3
        sbc G1
        beq @no
        bcc @no
        sta wrows
        dec a
        sta wlast
        lda W2
        sta wcols
        txa
        clc
        adc #LEFT
        sta wleft
        lda G1
        adc #ABOVE
        sta wtop
        stz k_column
        stz k_row
@no:    rts
x_claim: ldx #BLOCKS_N-1                ; blocks 16 to 31 for a picture and sprites; carry: a file has one of them
@a:     lda stored,x
        bne @no
        dex
        bne @a
        ldx #BLOCKS_N-1
@b:     inc stored,x
        dex
        bne @b
        lda #1
        sta touched
        clc
        rts
@no:    sec
        rts

; ---- the K2's kernel, one file at a time ----
; PATH, or what X says further: the folder, if the name at P1 does not begin with a /, and the name.  A: how long
path:   phx
        ldy #0
        lda (P1),y
        beq @own
        iny
        lda (P1),y
        cmp #'/'
        beq @own
        ldy #0
@f:     cpy FOLDER
        beq @own
        lda FOLDER+1,y
        cpy #0
        bne @g
        cmp #'/'
        bne @g
        iny                             ; (the kernel wants none at the beginning)
        bra @f
@g:     sta PATH,x
        inx
        iny
        bra @f
@own:   lda (P1)
        sta W
        ldy #0
@n:     cpy W
        beq @end
        iny
        lda (P1),y
        cpy #1
        bne @p
        cmp #'/'
        beq @n
@p:     sta PATH,x
        inx
        bra @n
@end:   stz PATH,x
        plx
        stx W
        txa
@len:   ldy PATH,x
        beq @l
        inx
        bra @len
@l:     txa
        sec
        sbc W
        rts
fromstr: lda #<STRBUF                   ; the path of the name in STRBUF is what the kernel gets
        sta P1
        lda #>STRBUF
        sta P1+1
        ldx #0
        jsr path
        sta $FD
        lda #<PATH
        sta $FB
        lda #>PATH
        sta $FC
        stz $F3
        stz $F4
        rts
answer: jsr NEXT                        ; what the kernel says about a file; keys are kept meanwhile
        bcc @a
        jsr YIELD
        bra answer
@a:     lda k_event
        cmp #$28
        bcc @k
        cmp #$3C
        bcs @k
        rts
@k:     jsr x_event
        bra answer
k_fopen: pha
        jsr fromstr
        pla
        sta $F5
        jsr $FF5C
        bcs knr
        sta STREAM
@w:     jsr answer
        cmp #$2A
        beq kyes
        cmp #$28
        beq kno
        cmp #$38
        bne @w
kno:    sec
knr:    rts
kyes:   clc
        rts
k_folders: jsr fromstr                  ; every folder in the path in STRBUF is made, if it is not there
        ldy #0
@a:     lda PATH,y
        beq @r
        iny
        cmp #'/'
        bne @a
        phy
        dey
        sty $FD
        jsr $FF84
        bcs @n
@w:     jsr NEXT
        bcc @g
        jsr YIELD
        bra @w
@g:     lda k_event
        cmp #$4A
        beq @n
        cmp #$48
        bne @w
@n:     ply
        bra @a
@r:     rts
k_fread: lda STREAM
        sta $F3
        lda #240
        sta $F4
        jsr $FF60
        bcs @r
        jsr answer
        cmp #$30
        beq @end
        cmp #$2C
        bne kno
        lda k_event+6
        beq @end
        pha
        sta $FD
        lda #<(STRBUF+1)
        sta $FB
        lda #>(STRBUF+1)
        sta $FC
        jsr $FF04
        pla
        clc
@r:     rts
@end:   lda #0
        clc
        rts
k_fwrite: sta LEFT_                     ; A bytes from STRBUF + 1
        lda #<(STRBUF+1)
        sta $FB
        lda #>(STRBUF+1)
        sta $FC
@a:     lda LEFT_
        beq kyes
        sta $FD
        lda STREAM
        sta $F3
        jsr $FF64
        bcs @r
        jsr answer
        cmp #$2E
        bne kno
        lda k_event+6
        beq kno
        clc
        adc $FB
        sta $FB
        bcc @b
        inc $FC
@b:     sec
        lda LEFT_
        sbc k_event+6
        sta LEFT_
        bra @a
@r:     rts
k_fclose: lda STREAM
        sta $F3
        jsr $FF68
        bcs @r
@w:     jsr answer
        cmp #$32
        beq kyes
        cmp #$38
        bne @w
@r:     rts
k_fdelete: jsr fromstr
        jsr $FF70
        bcs krts
        jsr answer
        cmp #$36
        bne kno
        clc
krts:   rts
k_frename: lda #<OLDNAME                ; OLDNAME gets the name in STRBUF
        sta P1
        lda #>OLDNAME
        sta P1+1
        ldx #0
        jsr path
        sta $FD
        lda #<STRBUF
        sta P1
        lda #>STRBUF
        sta P1+1
        ldx #132
        jsr path
        sta $FA
        lda #<PATH
        sta $FB
        lda #>PATH
        sta $FC
        lda #<(PATH+132)
        sta $F8
        lda #>(PATH+132)
        sta $F9
        stz $F3
        stz $F4
        jsr $FF6C
        bcs krts
        jsr answer
        cmp #$34
        bne kno
        clc
        rts
STREAM: .byte 0
LEFT_:  .byte 0
PATH:   .res 264

; ---- of the screen, the keys and the clock what needs not be there always ----
x_gotoxy: ldx R                         ; column R, line A, from 1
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

x_event: lda k_event                    ; what the kernel told: a key?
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
x_cursor: lda k_column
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

x_delay: sta DIVN                       ; AX thousandths of a second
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
x_clrscr: stz k_column
        lda wlast
        sta k_row
@a:     jsr where
        jsr blank
        dec k_row
        bpl @a
        stz k_row
        rts
x_clreol: jsr where
        sec
        lda wcols
        sbc k_column
        beq @r
        bcc @r
        jmp blanka
@r:     rts
x_rdline: stz INPOS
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
x_divaf: lda FAC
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
