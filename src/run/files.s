; files.s: files, the part that is always there.  The other part, which keeps them, is farfiles.s.
;
; A file that is open lies in the K2's memory as a whole: reset fetches it, close (or the end of the program) puts it on the card again if it was
; changed.  So seek costs nothing, and the card is not touched while a program works.
;
; A file variable:  its number while it is open, 0 if not;  a mark that it has a name;  its name, a string of 64 letters.
; What goes to a file or comes from it passes through STRBUF, for farfiles.s cannot see the program's variables.
        .export fassign,fopen,fclose,ferase,frename,fflush,feof,feoln,fseek,ffilepos,ffilesize,fend,fnl,fread,fwrite,fblread,fblwrite,frdln
        .export ioresult,iocheck,gcall,INF,p_fopen,p_fread,p_fwrite,p_fclose,p_fdelete,p_frename,p_folders,FMODE,FREC
INF     = $68                   ; the file that the next read takes from; high byte 0: the keyboard
FV      = $6A                   ; the file variable at work
FC      = $6C                   ; how many are still to come, and where in the program they are
FA      = $6E
MARK    = $A5
NAMES64 = 64
iores:  .byte 0                 ; what went wrong last
fopens: .byte 0                 ; how many are open
FMODE:  .byte 0                 ; for farfiles.s: 0 reset, 1 rewrite, 2 append
FREC:   .word 0                 ; bytes of one record, 0 for a text
FNUM:   .byte 0                 ; the file's number, from 1
FMANY:  .byte 0                 ; how many bytes

; the kernel's part, which lies in farfiles.s too: the tests have their own here
p_fopen: jmp k_fopen
p_fread: jmp k_fread
p_fwrite: jmp k_fwrite
p_fclose: jmp k_fclose
p_fdelete: jmp k_fdelete
p_frename: jmp k_frename
p_folders: jmp k_folders

ioresult: lda iores
        stz iores
        ldx #0
        rts
iocheck: lda iores
        beq fret
        stz iores
        ldx #1
        stx rt_error_io
        jmp rterror
; what is wrong first counts, until somebody asks
ioerror: ldx iores
        bne fret
        sta iores
fret:   rts

; the file variable at AX is at work now.  Does not come back when something is wrong already.  A: its number, and the flags with it
fuse:   sta FV
        stx FV+1
        lda iores
        bne @away
        lda (FV)
        sta FNUM
        rts
@away:  pla
        pla
        lda #0
        tax
        rts
; the same, and it must be open
fopened: sta FV
        stx FV+1
        lda iores
        bne @away
        ldy #1
        lda (FV),y
        cmp #MARK
        bne @no
        lda (FV)
        sta FNUM
        bne fret
@no:    lda #$04
        jsr ioerror
@away:  pla
        pla
        lda #0
        tax
        rts
fsee:   jsr fopened                     ; (when it is not open, this comes back all the same: iores says so)
        rts
; its name to STRBUF; it must have one, and is closed first
fnamed: ldy #1
        lda (FV),y
        cmp #MARK
        bne @no
        lda FNUM
        beq @name
        jsr fshut
@name:  lda #<STRBUF
        sta R
        lda #>STRBUF
        sta R+1
        lda #NAMES64
        sta L
        clc
        lda FV
        adc #2
        ldx FV+1
        bcc @a
        inx
@a:     jmp sasg
@no:    pla
        pla
        lda #$04
        jmp ioerror

fassign: pha                            ; assign: the string at AX is the name of the file at R
        lda R
        sta FV
        lda R+1
        sta FV+1
        lda #0
        sta (FV)
        lda #MARK
        ldy #1
        sta (FV),y
        lda #NAMES64
        sta L
        clc
        lda R
        adc #2
        sta R
        bcc @a
        inc R+1
@a:     pla
        jmp sasg

; reset, rewrite, append of the file at AX.   jsr fopen   .byte which   .word bytes of a record, 0 for a text
fopen:  sta W
        stx W+1
        pla
        sta P1
        pla
        sta P1+1
        ldy #1
        lda (P1),y
        sta FMODE
        iny
        lda (P1),y
        sta FREC
        iny
        lda (P1),y
        sta FREC+1
        clc
        lda P1
        adc #3
        tay
        lda P1+1
        adc #0
        pha
        phy
        lda W
        ldx W+1
        jsr fuse
        jsr fnamed
        ldy #F_OPEN
        jsr far
        sta (FV)
        cmp #0
        beq @r
        inc fopens
@r:     rts
fshut:  dec fopens                      ; FNUM is to be closed
        lda #0
        sta (FV)
        ldy #F_CLOSE
        jmp far
fclose: jsr fopened
        bra fshut
fflush: jsr fopened
        ldy #F_FLUSH
        jmp far
ferase: jsr fuse
        jsr fnamed
        ldy #F_ERASE
        jmp far
frename: ldy R                          ; the file at R gets the name at AX
        sty FV
        ldy R+1
        sty FV+1
        pha
        phx
        lda (FV)
        sta FNUM
        ldy iores
        bne @away
        jsr @first
        ldy iores
        bne @away
        lda #<STRBUF
        sta R
        lda #>STRBUF
        sta R+1
        lda #NAMES64
        sta L
        plx
        pla
        pha
        phx
        jsr sasg
        ldy #F_RENAME
        jsr far
        lda FV
        sta R
        lda FV+1
        sta R+1
        plx
        pla
        jmp fassign
@away:  pla
        pla
        rts
@first: jsr fnamed
        ldy #F_OLDNAME
        jmp far

feof:   jsr fopened
        ldy #F_EOF
        jmp far
feoln:  jsr fopened
        ldy #F_EOLN
        jmp far
ffilepos: jsr fopened
        ldy #F_POS
        jmp far
ffilesize: jsr fopened
        ldy #F_SIZE
        jmp far
fseek:  pha                             ; the file at R, to record AX
        phx
        lda R
        ldx R+1
        jsr fsee
        plx
        pla
        ldy iores
        bne @r
        ldy #F_SEEK
        jmp far
@r:     rts
; writing to a text: what was written goes to STRBUF, and from there to the file at AX
fend:   stz OUTSTR
        jsr fopened
        lda STRBUF
        sta FMANY
        ldy #F_PUT
        jmp far

fnl:    ldy #1                          ; the end of a line, as the Editor's files have it
        sty STRBUF
        ldy #10
        sty STRBUF+1
        bra fend

; AX bytes at L, of the file at R: read or write them
fread:  stz FMODE
fread1: jsr fblock
        bne @r
@a:     jsr fpiece
        beq @r
        ldy #F_GET
        jsr far
        cmp #0
        beq @end
        sta FMANY
        ldy #0
@b:     lda STRBUF+1,y
        sta (FA),y
        iny
        cpy FMANY
        bne @b
        jsr fnext
        bra @a
@end:   lda FMODE
        beq @bad
        jsr fpiece                      ; a last block that is not full: what CP/M has behind the end of a text
        beq @r
        ldy #0
        lda #26
@c:     sta (FA),y
        iny
        cpy FMANY
        bne @c
        rts
@bad:   lda #$99                        ; there are not so many any more
        jmp ioerror
@r:     rts
fwrite: jsr fblock
        bne @r
@a:     jsr fpiece
        beq @r
        ldy #0
@b:     lda (FA),y
        sta STRBUF+1,y
        iny
        cpy FMANY
        bne @b
        ldy #F_PUT
        jsr far
        lda iores
        bne @r
        jsr fnext
        bra @a
@r:     rts
fblock: sta FC                          ; Z: it can begin
        stx FC+1
        lda L
        sta FA
        lda L+1
        sta FA+1
        lda R
        ldx R+1
        jsr fsee
        lda iores
        rts
fpiece: lda FC+1                        ; how many bytes this time; Z: none
        beq @a
        lda #255
        sta FMANY
        rts
@a:     lda FC
        sta FMANY
        rts
fnext:  sec                             ; FMANY of them are done
        lda FC
        sbc FMANY
        sta FC
        bcs @a
        dec FC+1
@a:     clc
        lda FA
        adc FMANY
        sta FA
        bcc @b
        inc FA+1
@b:     rts
; the same with AX records of 128 bytes; afterwards AX says how many there were
fblread: ldy #F_LEFT                    ; never more than there are
        bra fbl
fblwrite: ldy #0
fbl:    sta FC
        stx FC+1
        sty FMODE
        lda R
        ldx R+1
        jsr fsee
        lda iores
        bne @none
        lda FC
        ldx FC+1
        ldy FMODE
        beq @a
        jsr far
@a:     pha
        phx
        stx FC                          ; * 128
        lsr FC
        ror a
        tax
        lda #0
        ror
        ldy FMODE
        beq @w
        jsr fread1
        bra @b
@w:     jsr fwrite
@b:     plx
        pla
        rts
@none:  lda #0
        tax
        rts

; readln: over the rest of the line, of the file INF
frdln:  lda INF
        ldx INF+1
        stz INF+1
        jsr fopened
        ldy #F_SKIP
        jmp far
; for text.s: the next word, letter or line of the file INF to STRBUF.  A: how many letters
ftake:  sty @y+1
        lda INF
        ldx INF+1
        stz INF+1
        jsr fopened
@y:     ldy #0
        jmp far

; the end of the program: nothing that was written gets lost
finish: ldy #G_END
        jsr far
        lda fopens
        beq @r
        ldy #F_ALL
        jmp far
@r:     rts

; jsr gcall   .byte what of far.s or gfx.s   .byte how many numbers, which are on the stack: they go to G0 and on
gcall:  ply
        sty P1
        ply
        sty P1+1
        ldy #2
        lda (P1),y
        asl
        tax
@a:     dex
        bmi @b
        sec
        lda SP
        sbc #1
        sta SP
        bcs @c
        dec SP+1
@c:     lda (SP)
        sta G0,x
        bra @a
@b:     dey
        lda (P1),y
        sta @y+1
        clc
        lda P1
        adc #2
        tay
        lda P1+1
        adc #0
        pha
        phy
@y:     ldy #0
        jmp far
