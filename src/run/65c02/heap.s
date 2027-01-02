; heap.s: the large heap, and the texts of any length that live in it (ansistring).
;
; Seen at $2000 while it is called, in a block of its own.  "big" in core.s leads here: HJOB says what to do, AX, R and L are what for.  Only a program calls
; this, nothing in far.s or gfx.s does.
;
; What the program has of a piece is its number, two bytes: where it begins, divided by 32.  So they reach all of the K2's 2 MB; 0 is none.  With the
; core Core2x the heap is what lies above 512 KB, 1.5 MB.  Without it, it is 64 KB of the blocks 16 to 31, if neither a picture nor files need them.
;
; Pieces are 32, 64, 128 ... bytes long, and the two halves of a larger one find each other again when both are free ("buddies"):  each begins at a
; multiple of its size, so the other half's place differs in one bit.  Before the data stand eight bytes:
;     0  its size: 5 for 32 bytes, 6 for 64 ...;  $80 more: it is free
;     2  how many variables have it
;     1  1: an array, which has eight more bytes before its things: how large one is, and where the table of what must be let go in it is (0: nothing)
;     4  the length;  6: of an array, how many things;      in a free one: the next free one of this size,  6: and the one before
; What is above 512 KB the kernel's tables do not lead to.  But bit 3 of $0000 lets the 65816 see all of the SRAM with addresses of 24 bits, lda [HS],y.  Then no
; table is used at all, so the copying itself (copy_flat in core.s) is done by what lies in block 0, which looks the same either way.  The K2's DMA would be shorter,
; but on the real machine it waits for the end of the picture, sixty times a second.  Everything goes through "xfer".
        .export H_BLOCK,heap_end
        .export H_DUP,H_DROP,H_SET,H_STR,H_CHR,H_PUSH,H_CAT,H_CMP,H_LEN,H_CHAR,H_SETC,H_COPY,H_POS,H_DEL,H_INS,H_SLEN
        .export H_ENTER,H_LEAVE,H_UNWIND,H_CLASS,H_REC,H_OBJ,H_WFIRST,H_WNEXT,H_WMORE,H_AVAIL,H_RASG,H_APP
        .export H_ALEN,H_ASET,H_IDX,H_AT,H_VAL,H_VPUT,H_XSET,H_GET,H_PUT,H_TAKE,H_STEP,H_SLICE
        .export H_JOIN,H_DELA,H_INSA,H_BYTES,H_OUT,H_BACK,H_A2U,H_U2A,H_W2U,H_C2W,H_UCMP,H_UPOS,H_OWN
SLOT4   = $0C
HP      = $64                   ; what is copied, seen at $8000 and $A000
HQ      = $66
HA      = $6A                   ; pieces
HB      = $6C
HC      = $6E
HL      = $70                   ; lengths
HM      = $72
HS      = $74                   ; from where, of all the K2's memory: three bytes,
HD      = $77                   ; where to,
HN      = $7A                   ; how many
HX      = $7C
HJOB    = $7D
HT      = $7E
SETUP   = 152                   ; the mistake: there is no more room

        .org $2000
hdr:    .res 8
hp_two:    .res 2
heads:  .res 40                 ; the first free one of each size, from 5 on, and before it nothing
cl:     .byte 0
hp_top:    .byte 0                 ; the largest size there is
hp_ready:  .byte 0
v4:     .byte 0
v5:     .byte 0
job:    .byte 0
tb:     .res 3
classes: .word 0
base:   .word 0
more_:  .byte 0
hp_left:   .byte 0
ent:    .res 6                  ; where, how many, how far apart
keep:   .word 0
wh:     .word 0
wo:     .word 0
owns:   .byte 0
vars_end: .res $2064-vars_end
        .word h_main                    ; (where "far" looks for it)
h_table: .word h_dup,h_drop,h_set,h_str,h_chr,h_push,h_cat,h_cmp,h_len,h_char,h_setc,h_copy,h_pos,h_del,h_ins,h_slen
        .word h_enter,h_leave,h_unwind,h_class,h_rec,h_obj,h_wfirst,h_wnext,h_wmore,h_avail,h_rasg,h_app
        .word h_alen,h_aset,h_idx,h_at,h_val,h_vput,h_xset,h_get,h_put,h_take,h_step,h_slice
        .word h_join,h_dela,h_insa,h_bytes,h_out,h_back,h_a2u,h_u2a,h_w2u,h_c2w,h_ucmp,h_upos,h_own
bufa:   .res 32
bufb:   .res 64
ua:     .word 0
un:     .word 0
uf:     .byte 0
ur:     .word 0
uc:     .word 0
uk:     .word 0
uw:     .word 0
wide_:  .byte 0
H_DUP   = 0
H_DROP  = 2
H_SET   = 4
H_STR   = 6
H_CHR   = 8
H_PUSH  = 10
H_CAT   = 12
H_CMP   = 14
H_LEN   = 16
H_CHAR  = 18
H_SETC  = 20
H_COPY  = 22
H_POS   = 24
H_DEL   = 26
H_INS   = 28
H_SLEN  = 30
H_ENTER = 32
H_LEAVE = 34
H_UNWIND = 36
H_CLASS = 38
H_REC   = 40
H_OBJ   = 42
H_WFIRST = 44
H_WNEXT = 46
H_WMORE = 48
H_AVAIL = 50
H_RASG  = 52
H_APP   = 54
H_ALEN = 56
H_ASET = 58
H_IDX = 60
H_AT = 62
H_VAL = 64
H_VPUT = 66
H_XSET = 68
H_GET = 70
H_PUT = 72
H_TAKE = 74
H_STEP = 76
H_SLICE = 78
H_JOIN = 80
H_DELA = 82
H_INSA = 84
H_BYTES = 86
H_OUT = 88
H_BACK = 90
H_A2U = 92
H_U2A = 94
H_W2U = 96
H_C2W = 98
H_UCMP = 100
H_UPOS = 102
H_OWN = 104

h_main: stx HX
        ldx heap_on
        bne @a
        inc heap_on                     ; the first time in this program
        stz hp_ready
        stz classes
        stz classes+1
        stz dying+1
        stz busy
@a:     pha
        clc
        lda HJOB
        adc #<h_table
        sta @go+1
        pla
        ldx HX
@go:    jmp (h_table)

; ---- where something is, in all of the memory ----  X: 0 for HS, 3 for HD
piece:  sta HS+1,x                      ; the piece AY, from its beginning
        sty HS+2,x
        stz HS,x
        lsr HS+2,x
        ror HS+1,x
        ror HS,x
        lsr HS+2,x
        ror HS+1,x
        ror HS,x
        lsr HS+2,x
        ror HS+1,x
        ror HS,x
        rts
data:   jsr piece                       ; its data
        lda HS,x
        ora #8
        sta HS,x
        rts
plus:   clc                             ; and AY bytes behind that
        adc HS,x
        sta HS,x
        tya
        adc HS+1,x
        sta HS+1,x
        bcc @r
        inc HS+2,x
@r:     rts
here_:  sta HS,x                        ; AY: a place in this block
        tya
        clc
        adc #$20                        ; (block 58 begins at $074000)
        sta HS+1,x
        lda #7
        sta HS+2,x
        rts
near:   sta HS,x                        ; AY: an address of the program's
        cpy #$20
        bcc @low
        tya
        and #$1F
        sta HS+1,x
        tya
        lsr
        lsr
        lsr
        lsr
        lsr
        tay
        lda #RUNS_IN                    ; (at $2000 we are ourselves)
        cpy #1
        beq @a
        lda $0008,y
@a:     pha
        lsr
        lsr
        lsr
        sta HS+2,x
        pla
        asl
        asl
        asl
        asl
        asl
        ora HS+1,x
        sta HS+1,x
        rts
@low:   sty HS+1,x
        stz HS+2,x
        rts
count1: ldy #0
many:   sta HN                          ; AY bytes
        sty HN+1

; ---- HN bytes from HS to HD ----
xfer:   lda HN
        ora HN+1
        beq @none
        lda HS+2
        ora HD+2
        cmp #8
        bcs long
        lda SLOT4
        pha
        lda SLOT5
        pha
@loop:  lda HS                          ; as far as the end of a page, of either
        cmp HD
        bcs @a
        lda HD
@a:     eor #$FF
        inc a
        sta W                           ; 0: 256
        ldy HN+1
        bne @ok
        tay
        beq @take
        cmp HN
        bcc @ok
@take:  lda HN
        sta W
@ok:    ldx #0
        jsr seen
        sta SLOT4
        ldx #3
        jsr seen
        sta SLOT5
        lda HS
        sta HP
        lda HS+1
        and #$1F
        ora #$80
        sta HP+1
        lda HD
        sta HQ
        lda HD+1
        and #$1F
        ora #$A0
        sta HQ+1
        ldy #0
@copy:  lda (HP),y
        sta (HQ),y
        iny
        cpy W
        bne @copy
        lda W
        ldy #0
        cmp #1
        bcs @b
        iny
@b:     sty W+1
        ldx #0
        jsr plus
        lda W
        ldy W+1
        ldx #3
        jsr plus
        sec
        lda HN
        sbc W
        sta HN
        lda HN+1
        sbc W+1
        sta HN+1
        ora HN
        bne @loop
        pla
        sta SLOT5
        pla
        sta SLOT4
@none:  rts
seen:   lda HS+1,x                      ; in which block
        lsr
        lsr
        lsr
        lsr
        lsr
        sta W+1
        lda HS+2,x
        asl
        asl
        asl
        ora W+1
        rts
long:   stz W                           ; 256 at a time, and no interrupt in between, for its code would not be there
@page:  lda HN+1
        beq @last
        jsr @some
        inc HS+1
        bne @a
        inc HS+2
@a:     inc HD+1
        bne @b
        inc HD+2
@b:     dec HN+1
        bra @page
@last:  lda HN
        beq @r
        sta W
@some:  ldy #0
        php
        sei
        jsr copy_flat
        plp
@r:     rts

; ---- two bytes of the program's, at P1 ----
view:   lda SLOT4                       ; P1 is changed so that it can be seen
        sta v4
        lda SLOT5
        sta v5
        lda P1+1
        and #$E0
        cmp #$20
        bne @r
        lda #RUNS_IN
        sta SLOT4
        inc a
        sta SLOT5
        lda P1+1
        adc #$5F                        ; (carry is set)
        sta P1+1
@r:     rts
nget:   jsr view                        ; AX
        ldy #1
        lda (P1),y
        tax
        lda (P1)
        bra unview
nput:   pha
        jsr view
        ldy #1
        txa
        sta (P1),y
        pla
        sta (P1)
unview: ldy v4
        sty SLOT4
        ldy v5
        sty SLOT5
        rts
rget:   lda R                           ; those at R
        ldy R+1
        sta P1
        sty P1+1
        bra nget
rput:   ldy R
        sty P1
        ldy R+1
        sty P1+1
        bra nput

; ---- the eight bytes before the data ----
gethdr: ldx #0                          ; of the piece AY
        jsr piece
        ldx #3
        lda #<hdr
        ldy #>hdr
        jsr here_
        lda #8
        jmp count1
puthdr: ldx #3
        jsr piece
        ldx #0
        lda #<hdr
        ldy #>hdr
        jsr here_
        lda #8
        jmp count1
; two bytes of the piece AY, from X on, become what is in two
puttwo: phx
        ldx #3
        jsr piece
        pla
        ora HD
        sta HD
        ldx #0
        lda #<hp_two
        ldy #>hp_two
        jsr here_
        lda #2
        jmp count1

; ---- the heap ----
bitl:   .byte 1,2,4,8,16,32,64,128,0,0,0,0,0,0,0
bith:   .byte 0,0,0,0,0,0,0,0,1,2,4,8,16,32,64

; which size does it take for HL bytes?  X;  carry: there is none so large
class:  clc
        lda HL
        adc #7
        sta W
        lda HL+1
        adc #0
        sta W+1
        bcs @r
        ldx #5
        ldy #5
@a:     lsr W+1
        ror W
        dey
        bne @a
@b:     lda W
        ora W+1
        clc
        beq @r
        inx
        lsr W+1
        ror W
        bra @b
@r:     rts

full:   lda #SETUP
        jmp rterror

; a new piece for HL bytes: HC.  One variable has it, and its length is HL
alloc:  jsr class
        bcs full
        stx cl
        lda hp_ready
        bne @find
        phx
        jsr setup
        plx
@find:  txa
        asl
        tay
        lda heads+1,y                   ; (a piece's number is never below 256)
        bne @got
        inx
        cpx hp_top
        bcc @find
        beq @find
        bra full
@got:   sta HC+1
        lda heads,y
        sta HC
        phx
        ldy HC+1
        jsr gethdr
        plx
        txa
        asl
        tay
        lda hdr+4                       ; the next one is the first now
        sta heads,y
        lda hdr+5
        sta heads+1,y
        beq @split
        phx
        stz hp_two
        stz hp_two+1
        lda hdr+4
        ldy hdr+5
        ldx #6
        jsr puttwo
        plx
@split: cpx cl
        beq @done
        dex
        phx
        clc                             ; its upper half is free again
        lda HC
        adc bitl-5,x
        sta HB
        lda HC+1
        adc bith-5,x
        sta HB+1
        jsr push
        plx
        bra @split
@done:  stx hdr
        stz hdr+1
        stz hdr+6
        stz hdr+7
        lda #1
        sta hdr+2
        stz hdr+3
        lda HL
        sta hdr+4
        lda HL+1
        sta hdr+5
        lda HC
        ldy HC+1
        jmp puthdr

push:   txa                             ; the piece HB of the size X is free
        ora #$80
        sta hdr
        txa
        asl
        tay
        lda heads,y
        sta hdr+4
        lda heads+1,y
        sta hdr+5
        lda HB
        sta heads,y
        sta hp_two
        lda HB+1
        sta heads+1,y
        sta hp_two+1
        stz hdr+6
        stz hdr+7
        tay
        lda HB
        jsr puthdr
        ldy hdr+5
        beq @r
        lda hdr+4
        ldx #6
        jmp puttwo
@r:     rts

; the piece HB goes back;  X: its size
back_:  stx cl
        cpx hp_top
        beq @alone
        lda HB                          ; is the other half free as well?
        eor bitl-5,x
        sta HC
        lda HB+1
        eor bith-5,x
        sta HC+1
        tay
        lda HC
        jsr gethdr
        ldx cl
        txa
        ora #$80
        cmp hdr
        bne @alone
        lda hdr+4                       ; it leaves the list
        sta hp_two
        lda hdr+5
        sta hp_two+1
        ldy hdr+7
        beq @first
        lda hdr+6
        ldx #4
        jsr puttwo
        bra @n
@first: txa
        asl
        tay
        lda hp_two
        sta heads,y
        lda hp_two+1
        sta heads+1,y
@n:     lda hdr+6
        sta hp_two
        lda hdr+7
        sta hp_two+1
        ldy hdr+5
        beq @join
        lda hdr+4
        ldx #6
        jsr puttwo
@join:  ldx cl
        lda HC+1                        ; both together begin where the lower one does
        and HB+1
        sta HB+1
        lda HC
        and HB
        sta HB
        inx
        bra back_
@alone: ldx cl
        jmp push

setup:  ldx #39
@a:     stz heads,x
        dex
        bpl @a
        inc hp_ready
        lda #19
        sta hp_top
        lda $D6A7                       ; is it a Core2x?
        bpl @small
        lda #<mark_                     ; and is there memory from $080000 on?  (An early description of it has the flash there)
        ldy #>mark_
        ldx #0
        jsr here_
        ldx #3
        jsr @high
        lda #<hp_two
        ldy #>hp_two
        jsr here_
        ldx #0
        jsr @high
        lda hp_two
        cmp mark_
        bne @small
        lda hp_two+1
        cmp mark_+1
        bne @small
        lda #$40                        ; from 512 KB on, three times 512 KB
@b:     pha
        sta HB+1
        stz HB
        ldx #19
        jsr push
        pla
        clc
        adc #$40
        bne @b
        rts
@high:  stz HS,x
        stz HS+1,x
        lda #8
        sta HS+2,x
        lda #2
        jsr count1
        ldx #3
        rts
@small: lda #16
        sta hp_top
        lda SLOT4
        pha
        lda #FARS
        sta SLOT4
        ldx #1                          ; eight blocks in a row that no file, picture or code has: 24 to 31, or 16 to 23
        ldy #$18
        jsr @free
        beq @take
        ldx #9
        ldy #$10
        jsr @free
        beq @take
        pla
        sta SLOT4
        stz hp_ready
        jmp full
@take:  sty HB+1
        stz HB
        ldy #8
@c:     inc stored+$6000,x
        inx
        dey
        bne @c
        lda #1
        sta touched+$6000
        pla
        sta SLOT4
        ldx #16
        jmp push
@free:  phx
        lda #8
        sta W
        lda #0
@d:     ora stored+$6000,x
        inx
        dec W
        bne @d
        plx
        cmp #0
        rts

mark_:  .byte $4B,$32
; ---- who has it ----
h_dup:  ldy HX                          ; one more has the piece AX
        beq @r
        pha
        jsr gethdr
        inc hdr+2
        bne @a
        inc hdr+3
@a:     pla
        pha
        ldy HX
        jsr puthdr
        pla
@r:     ldx HX
        rts
h_drop: ldy HX
; one less has the piece AY;  the last one: it goes back
drop:   cpy #0
        beq @r
        sta HB
        sty HB+1
        jsr gethdr
        lda hdr+2
        bne @a
        dec hdr+3
@a:     dec hdr+2
        lda hdr+2
        ora hdr+3
        beq @gone
        lda HB
        ldy HB+1
        jmp puthdr
@gone:  lda hdr+1
        bne @array
        ldx hdr
        jmp back_
@r:     rts
@array: lda dying                       ; its things go too, and those may be arrays.  So they wait in a list, which goes on in hdr+2
        sta hdr+2
        lda dying+1
        sta hdr+3
        lda HB
        sta dying
        ldy HB+1
        sty dying+1
        jsr puthdr
reap:   lda busy
        bne @q
        inc busy
@next:  lda dying
        sta fp
        ldy dying+1
        sty fp+1
        beq @none
        jsr gethdr
        lda hdr+2
        sta dying
        lda hdr+3
        sta dying+1
        jsr whole
        lda #1
        jsr things
        lda fp
        sta HB
        ldy fp+1
        sty HB+1
        jsr gethdr
        ldx hdr
        jsr back_
        bra @next
@none:  stz busy
@q:     rts
h_set:  pha                             ; the variable at R gets the piece AX, which is nobody else's
        jsr rget
        sta HA
        stx HA+1
        pla
        ldx HX
        jsr rput
        lda HA
        ldy HA+1
        bra drop

lenof:  cpy #0                          ; of the piece AY: AX
        beq @no
        jsr gethdr
        lda hdr+4
        ldx hdr+5
        rts
@no:    lda #0
        tax
        rts
h_len:  sta HA                          ; L: 1 it goes away
        ldy HX
        sty HA+1
        jsr lenof
len_:   pha
        phx
        lda L
        beq @r
        lda HA
        ldy HA+1
        jsr drop
@r:     plx
        pla
        rts

; ---- from texts of up to 255 letters, and back ----
h_str:  sta P1                          ; the text at AX
        sta keep
        stx P1+1
        stx keep+1
        jsr nget
        cmp #0
        beq @empty
        sta HL
        stz HL+1
        jsr alloc
        ldx #0
        lda keep
        ldy keep+1
        jsr near
        ldx #0
        lda #1
        ldy #0
        jsr plus
        jmp fill
@empty: tax
        rts
h_chr:  sta bufa                        ; the letter A
        lda #1
        sta HL
        stz HL+1
        jsr alloc
        ldx #0
        lda #<bufa
        ldy #>bufa
        jsr here_
fill:   lda HC                          ; HL bytes from HS to the new piece HC, and that is the answer
        ldy HC+1
        ldx #3
        jsr data
        lda HL
        ldy HL+1
        jsr many
hp_answer: lda HC
        ldx HC+1
        rts

h_wfirst: sta wh                        ; the text AX is to be written;  L: 1 it goes away then
        stx wh+1
        lda L
        sta owns
        stz wo
        stz wo+1
        rts
h_wmore: lda wh                         ; is there more?
        ldy wh+1
        jsr lenof
        sec
        sbc wo
        sta W
        txa
        sbc wo+1
        ora W
        beq @r
        lda #1
        rts
@r:     lda owns
        beq @z
        lda wh
        ldy wh+1
        jsr drop
        lda #0
@z:     rts
h_push: jsr h_wfirst                    ; the first 255 letters of AX, as a string on the stack
        jsr h_wnext
        inc SP+1
        lda owns
        beq @r
        lda wh
        ldy wh+1
        jsr drop
@r:     lda SP
        ldx SP+1
        dex
        rts
h_wnext: jsr room                       ; the next ones: AX is where they are
        lda wh
        ldy wh+1
        jsr lenof
        sec
        sbc wo
        tay
        txa
        sbc wo+1
        beq @a
        ldy #255
@a:     sty HL
        lda SP
        sta P1
        ldx SP+1
        stx P1+1
        jsr view
        tya
        lda HL
        sta (P1)
        jsr unview
        ldx #3
        lda SP
        ldy SP+1
        jsr near
        ldx #3
        lda #1
        ldy #0
        jsr plus
        ldx #0
        lda wh
        ldy wh+1
        beq @none
        jsr data
        lda wo
        ldy wo+1
        ldx #0
        jsr plus
        lda HL
        jsr count1
@none:  clc
        lda HL
        adc wo
        sta wo
        bcc @b
        inc wo+1
@b:     lda SP
        ldx SP+1
        rts

; ---- two of them ----  AX and R;  L: 1 the first is in no variable and goes away, 2 the second
both:   sta HA                          ; HL, HM: how long they are
        ldy HX
        sty HA+1
        jsr lenof
        sta HL
        stx HL+1
        lda R
        ldy R+1
        jsr lenof
        sta HM
        stx HM+1
        rts
away:   lda L                           ; those that nobody has
        lsr
        bcc @a
        lda HA
        ldy HA+1
        jsr drop
@a:     lda L
        and #2
        beq @r
        lda R
        ldy R+1
        jmp drop
@r:     rts
h_app:  pha                             ; the text AX, which is in no variable, goes behind what the variable at R has.  A: 1 if it had 255 letters
        phx
        tay
        lda R
        pha
        lda R+1
        pha
        jsr rget
        sta HA
        stx HA+1
        ply
        pla
        plx
        stx R+1
        plx
        stx R
        pha
        phy
        lda #3
        sta L
        lda HA
        ldx HA+1
        stx HX
        jsr h_cat
        ply
        sty R+1
        ply
        sty R
        jsr rput
        ldx #0
        lda HM
        inc a
        beq @yes
        txa
        rts
@yes:   inc a
        rts
h_cat:  jsr both
        lda HM
        ora HM+1
        bne @a
        lda HA                          ; nothing comes behind it
        ldy HA+1
        ldx #1
        bra @is
@a:     lda HL
        ora HL+1
        bne @b
        lda R
        ldy R+1
        ldx #2
@is:    sty HX
        pha
        txa
        and L
        bne @mine
        pla
        jmp h_dup
@mine:  pla
        ldx HX
        rts
@b:     clc
        lda HL
        sta W2
        adc HM
        sta HL
        lda HL+1
        sta W2+1
        adc HM+1
        sta HL+1
        bcc @c
        jmp full
@c:     lda L                           ; the first one is nobody's, and still has room: the second goes behind it
        lsr
        bcc @new
        lda HA
        ldy HA+1
        jsr gethdr
        lda hdr+2
        dec a
        ora hdr+3
        bne @new
        jsr class
        bcs @new
        cpx hdr
        beq @in
        bcs @new
@in:    lda HL
        sta hdr+4
        lda HL+1
        sta hdr+5
        lda HA
        sta HC
        ldy HA+1
        sty HC+1
        jsr puthdr
        lda #2
        and L
        sta L
        bra @second
@new:   jsr alloc
        lda HA
        ldy HA+1
        ldx #0
        jsr data
        lda HC
        ldy HC+1
        ldx #3
        jsr data
        lda W2
        ldy W2+1
        jsr many
@second: lda R
        ldy R+1
        ldx #0
        jsr data
        lda HC
        ldy HC+1
        ldx #3
        jsr data
        lda W2
        ldy W2+1
        ldx #3
        jsr plus
        lda HM
        ldy HM+1
        jsr many
        lda HC
        sta keep
        lda HC+1
        sta keep+1
        jsr away
        lda keep
        ldx keep+1
        rts

; A: $FF, 0 or 1, as AX is less than R, the same, or more
h_cmp:  jsr both
        stz W2
        stz W2+1
@loop:  sec                             ; the next 32 of each, or as many as there are
        lda HL
        sbc W2
        sta HT
        lda HL+1
        sbc W2+1
        beq @a
        lda #32
        sta HT
@a:     sec
        lda HM
        sbc W2
        tax
        lda HM+1
        sbc W2+1
        bne @b
        cpx HT
        bcs @b
        stx HT
@b:     lda HT
        beq @end
        cmp #33
        bcc @c
        lda #32
        sta HT
@c:     lda HA
        ldy HA+1
        ldx #<bufa
        jsr piecew
        lda R
        ldy R+1
        ldx #<bufb
        jsr piecew
        ldx #0
@d:     lda bufa,x
        cmp bufb,x
        bne @differ
        inx
        cpx HT
        bne @d
        clc
        txa
        adc W2
        sta W2
        bcc @loop
        inc W2+1
        bra @loop
@end:   lda HL                          ; one is the beginning of the other
        cmp HM
        lda HL+1
        sbc HM+1
        bcc @less
        lda HL
        eor HM
        sta HT
        lda HL+1
        eor HM+1
        ora HT
        beq @is
        bra @more
@differ: lda wide_                      ; two bytes a letter: the upper one says it, if it is not the same
        beq @one
        txa
        ora #1
        tax
        lda bufa,x
        cmp bufb,x
        bne @two
        dex
@one:   lda bufa,x
        cmp bufb,x
@two:   bcc @less
@more:  lda #1
        bra @is
@less:  lda #$FF
@is:    pha
        jsr away
        pla
        ldx #0
        rts
; HT bytes of the piece AY, from W2 on, to the place X in the page of bufa
piecew: phx
        ldx #0
        jsr data
        lda W2
        ldy W2+1
        ldx #0
        jsr plus
        pla
        ldy #>bufa
        ldx #3
        jsr here_
        lda HT
        jmp count1

; ---- single letters ----
inside: sta HM                          ; is HM, from now on from 0, one of the piece HA?
        lda HX
        sta HM+1
        lda HM
        bne @a
        dec HM+1
@a:     dec HM
        lda HA
        ldy HA+1
        jsr lenof
        sta HL
        stx HL+1
        lda HM
        cmp HL
        lda HM+1
        sbc HL+1
        bcs @no
        rts
@no:    lda #$90
        jmp rterror
h_char: ldy R                           ; the letter number AX of R
        sty HA
        ldy R+1
        sty HA+1
        jsr inside
        ldx #0
        jsr spot
        ldx #3
        lda #<bufa
        ldy #>bufa
        jsr here_
        lda #1
        jsr count1
        lda bufa
        ldx #0
        rts
spot:   phx                             ; X: 0 HS, 3 HD: that letter
        lda HA
        ldy HA+1
        jsr data
        plx
        lda HM
        ldy HM+1
        jmp plus
h_setc: pha                             ; and it becomes L, in the variable at R
        jsr rget
        sta HA
        stx HA+1
        pla
        jsr inside
        lda hdr+2                       ; if others have the text too, this one gets its own
        dec a
        ora hdr+3
        beq @own
        jsr alloc
        lda HA
        ldy HA+1
        ldx #0
        jsr data
        jsr fill
        jsr rput
        lda HA
        ldy HA+1
        jsr drop
        jsr rget
        sta HA
        stx HA+1
@own:   lda L
        sta bufa
        ldx #0
        lda #<bufa
        ldy #>bufa
        jsr here_
        ldx #3
        jsr spot
        lda #1
        jmp count1

; ---- pieces of a text ----
; HM: from which letter on, from 0;  HL: how many, of a text whose length is in AX.  Both are made to fit.  Zero: there are none
cut:    sta W2
        stx W2+1
        lda HM+1                        ; below the first: from the first on
        bmi @zero
        ora HM
        bne @a
@zero:  lda #1
        sta HM
        stz HM+1
@a:     lda HM
        bne @b
        dec HM+1
@b:     dec HM
        sec                             ; what is left from there on
        lda W2
        sbc HM
        sta W2
        lda W2+1
        sbc HM+1
        sta W2+1
        bcc @none
        lda HL+1
        bmi @none
        lda W2
        cmp HL
        lda W2+1
        sbc HL+1
        bcs @c
        lda W2
        sta HL
        lda W2+1
        sta HL+1
@c:     lda HL
        ora HL+1
        rts
@none:  stz HL
        stz HL+1
        lda #0
        rts
h_copy: jsr @part                       ; AX letters of R, from the number L on;  R goes away
        sta keep
        stx keep+1
        lda R
        ldy R+1
        jsr drop
        lda keep
        ldx keep+1
        rts
@part:  sta HL
        stx HL+1
        lda L
        sta HM
        lda L+1
        sta HM+1
        lda R
        sta HA
        ldy R+1
        sty HA+1
        jsr lenof
        jsr cut
        beq @no
        jsr alloc
        ldx #0
        jsr spot
        jmp fill
@no:    tax
        rts

h_del:  sta HL                          ; AX letters of the variable at R go, from the number L on
        stx HL+1
        lda L
        sta HM
        lda L+1
        sta HM+1
        bmi @r
        ora HM
        beq @r
        jsr rget
        sta HA
        stx HA+1
        txa
        tay
        lda HA
        jsr lenof
        sta keep
        stx keep+1
        jsr cut
        beq @r
        lda HL                          ; HT: so many go
        sta HT
        lda HL+1
        sta HT+1
        sec
        lda keep
        sbc HL
        sta HL
        lda keep+1
        sbc HL+1
        sta HL+1
        ora HL
        bne @some
        sta HC
        sta HC+1
        bra put
@some:  jsr alloc
        lda HA                          ; what is before them,
        ldy HA+1
        ldx #0
        jsr data
        lda HC
        ldy HC+1
        ldx #3
        jsr data
        lda HM
        ldy HM+1
        jsr many
        clc                             ; and what is behind
        lda HM
        adc HT
        pha
        lda HM+1
        adc HT+1
        tay
        pla
        jsr tail
        bra put
@r:     rts
put:    lda HC
        ldx HC+1
        stx HX
        jmp h_set
; the rest of HA from AY on, to the end of HC, whose length is HL, from HM on
tail:   pha
        phy
        lda HA
        ldy HA+1
        ldx #0
        jsr data
        ply
        pla
        ldx #0
        jsr plus
        lda HC
        ldy HC+1
        ldx #3
        jsr data
        lda HM
        ldy HM+1
        ldx #3
        jsr plus
        sec
        lda HL
        sbc HM
        pha
        lda HL+1
        sbc HM+1
        tay
        pla
        jmp many

h_ins:  jsr @in                         ; the text L goes into the variable at R, before the letter number AX.  L itself is not needed then
        lda L
        ldy L+1
        jmp drop
@in:    sta HM
        stx HM+1
        lda L
        ldy L+1
        jsr lenof
        sta HT
        stx HT+1
        ora HT+1
        beq @r
        jsr rget
        sta HA
        stx HA+1
        txa
        tay
        lda HA
        jsr lenof
        sta HL
        stx HL+1
        lda HM+1                        ; from 0 on, and at most at the end
        bmi @zero
        ora HM
        beq @a
        lda HM
        bne @b
        dec HM+1
@b:     dec HM
        lda HL
        cmp HM
        lda HL+1
        sbc HM+1
        bcs @a
        lda HL
        sta HM
        lda HL+1
        sta HM+1
        bra @a
@zero:  stz HM
        stz HM+1
@a:     clc
        lda HL
        adc HT
        sta HL
        lda HL+1
        adc HT+1
        sta HL+1
        bcc @c
        jmp full
@c:     jsr alloc
        lda HC
        ldy HC+1
        ldx #3
        jsr data
        ldy HA+1
        beq @new
        lda HA
        ldx #0
        jsr data
        lda HM
        ldy HM+1
        jsr many
@new:   lda HC
        ldy HC+1
        ldx #3
        jsr data
        lda HM
        ldy HM+1
        ldx #3
        jsr plus
        lda L
        ldy L+1
        ldx #0
        jsr data
        lda HT
        ldy HT+1
        jsr many
        lda HM
        pha
        lda HM+1
        pha
        clc
        lda HM
        adc HT
        sta HM
        lda HM+1
        adc HT+1
        sta HM+1
        ply
        pla
        ldx HA+1
        beq @d
        jsr tail
@d:     jmp put
@r:     rts

h_slen: sta HL                          ; the text in the variable at R is AX letters long now
        stx HL+1
        txa
        bmi @none
        ora HL
        bne @a
@none:  stz HC
        stz HC+1
        jmp put
@a:     jsr rget
        sta HA
        stx HA+1
        txa
        tay
        lda HA
        jsr lenof
        sta HM
        stx HM+1
        ldy HA+1
        beq @new
        lda hdr+2                       ; its own, and there is room
        dec a
        ora hdr+3
        bne @new
        jsr class
        bcs @new
        cpx hdr
        bne @new
        lda HL
        sta hdr+4
        lda HL+1
        sta hdr+5
        lda HA
        ldy HA+1
        jmp puthdr
@new:   jsr alloc
        lda HA
        ldy HA+1
        beq @put
        ldx #0
        jsr data
        lda HC
        ldy HC+1
        ldx #3
        jsr data
        lda HL                          ; as many as both have
        cmp HM
        lda HL+1
        sbc HM+1
        bcs @b
        lda HL
        ldy HL+1
        bra @c
@b:     lda HM
        ldy HM+1
@c:     jsr many
@put:   jmp put

; where in R is AX?  0: nowhere.  L as before
h_pos:  jsr @where
        pha
        phx
        jsr away
        plx
        pla
        rts
@where: ldy L
        phy
        jsr h_pos_
        ply
        sty L
        rts
h_pos_: jsr both                        ; HL: how long is what is looked for,  HM: in what
        lda HL
        ora HL+1
        beq @no
        stz W2
        stz W2+1
        lda #32                         ; bufa: its beginning, HX of it
        ldy HL+1
        bne @a
        cmp HL
        bcc @a
        lda HL
@a:     sta HX
        sta HT
        lda HA
        ldy HA+1
        ldx #<bufa
        jsr piecew
@next:  clc                             ; does it still fit behind W2?
        lda W2
        adc HL
        tax
        lda W2+1
        adc HL+1
        bcs @no
        cpx HM
        sta HT
        sbc HM+1
        bcc @fits
        cpx HM
        bne @no
        lda HT
        cmp HM+1
        beq @fits
@no:    lda #0
        tax
        rts
@fits:  lda #64                         ; bufb: from there on, up to 64
        sta HT
        sec
        lda HM
        sbc W2
        tax
        lda HM+1
        sbc W2+1
        bne @b
        cpx HT
        bcs @b
        stx HT
@b:     lda R
        ldy R+1
        ldx #<bufb
        jsr piecew
        sec
        lda HT                          ; so many places can be tried in it
        sbc HX
        inc a
        sta W
        stz HD
@try:   ldy HD
        ldx #0
@c:     lda bufa,x
        cmp bufb,y
        bne @not
        iny
        inx
        cpx HX
        bne @c
        clc
        lda W2
        adc HD
        sta P2
        lda W2+1
        adc #0
        sta P2+1
        jsr @long
        beq @found
@not:   inc HD
        dec W
        bne @try
        clc
        lda W2
        adc HD
        sta W2
        bcc @next
        inc W2+1
        bra @next
@found: lda P2
        ldx P2+1
        inc a
        bne @r
        inx
@r:     rts
; the first 32 are the same; is the rest?
@long:  lda HL+1
        bne @l
        lda HL
        cmp #33
        bcs @l
        lda #0
        rts
@l:     lda W
        pha
        lda HD
        pha
        lda W2
        pha
        lda W2+1
        pha
        lda HA
        pha
        lda HA+1
        pha
        lda HM
        pha
        lda HM+1
        pha
        lda HL
        pha
        lda HL+1
        pha
        lda P2                          ; (seldom: so the simple way, a copy of that piece)
        pha
        lda P2+1
        pha
        lda HA
        sta keep
        lda HA+1
        sta keep+1
        lda R
        sta HA
        lda R+1
        sta HA+1
        lda P2
        sta HM
        lda P2+1
        sta HM+1
        jsr alloc
        ldx #0
        jsr spot
        jsr fill
        lda HX
        pha
        lda R
        pha
        lda R+1
        pha
        lda keep
        sta R
        lda keep+1
        sta R+1
        lda #1
        sta L
        lda HC
        ldx HC+1
        stx HX
        jsr h_cmp
        sta keep
        pla
        sta R+1
        pla
        sta R
        pla
        sta HX
        pla
        sta P2+1
        pla
        sta P2
        pla
        sta HL+1
        pla
        sta HL
        pla
        sta HM+1
        pla
        sta HM
        pla
        sta HA+1
        pla
        sta HA
        pla
        sta W2+1
        pla
        sta W2
        pla
        sta HD
        pla
        sta W
        lda HX                          ; bufa again
        sta HT
        lda W2
        pha
        lda W2+1
        pha
        lda HD
        pha
        lda W
        pha
        stz W2
        stz W2+1
        lda HA
        ldy HA+1
        ldx #<bufa
        jsr piecew
        pla
        pha
        clc
        adc HX                          ; and bufb
        dec a
        sta HT
        tsx
        lda $0102,x
        pha
        clc
        adc HT
        sta HT
        pla
        tsx
        lda $0104,x
        sta W2
        lda $0103,x
        sta W2+1
        lda R
        ldy R+1
        ldx #<bufb
        jsr piecew
        pla
        sta W
        pla
        sta HD
        pla
        sta W2+1
        pla
        sta W2
        lda keep
        rts

; ---- the variables of a procedure, a record or an object ----
; A table says where they are:  how many entries;  for each, two bytes each: where the first one is, how many, how far apart.  The compiler makes it: heap.c.
settab: ldy HX                          ; A, HX: the table.  From now on it is found in all of the memory, for its block may be away later
        ldx #0
        jsr near
        lda HS
        sta tb
        lda HS+1
        sta tb+1
        lda HS+2
        sta tb+2
        rts
some:   phx                             ; X: how many bytes of it come to ent
        lda tb
        sta HS
        lda tb+1
        sta HS+1
        lda tb+2
        sta HS+2
        ldx #3
        lda #<ent
        ldy #>ent
        jsr here_
        pla
        pha
        jsr count1
        pla
skip_:  clc
        adc tb
        sta tb
        bcc @r
        inc tb+1
        bne @r
        inc tb+2
@r:     rts
; job: 0 they begin as nothing, 1 nobody has them any more, 2 there is one more who has them;  base: what the places count from;  tb: at the number
each:   sta job
        ldx #1
        jsr some
        lda ent
        sta more_
each_:  lda more_
        bne @a
        rts
@a:     dec more_
        ldx #6
        jsr some
        clc
        lda base
        adc ent
        sta ent
        lda base+1
        adc ent+1
        sta ent+1
@one:   lda ent
        sta P1
        lda ent+1
        sta P1+1
        ldx job
        bne @b
        lda #0
        jsr nput
        bra @c
@b:     jsr nget
        cpx #0
        beq @c
        stx HX
        ldy job
        dey
        beq @d
        jsr h_dup
        bra @c
@d:     ldy HX
        jsr drop
@c:     clc
        lda ent
        adc ent+4
        sta ent
        lda ent+1
        adc ent+5
        sta ent+1
        lda ent+2
        bne @e
        dec ent+3
@e:     dec ent+2
        lda ent+2
        ora ent+3
        bne @one
        bra each_

; A procedure's table has before that:  where in the zero page the address of its variables is (0: these are the program's);  where among them seven bytes are
; for us (2): the procedure before (its seven bytes), the table, that address;  how many of the entries are parameters, which have their values already.
h_enter: jsr settab                     ; it begins, AX is its table
        ldx #4
        jsr some
        stz base
        stz base+1
        ldx ent
        beq @main
        lda 0,x
        sta base
        lda 1,x
        sta base+1
        clc
        lda base
        adc ent+1
        sta HB
        lda base+1
        adc ent+2
        sta HB+1
        lda notes
        ldx notes+1
        ldy #0
        jsr note
        lda tb
        ldx tb+1
        ldy #2
        jsr note
        lda tb+2
        ldx base
        ldy #4
        jsr note
        ldy #5
        jsr note5
        lda HB
        sta notes
        lda HB+1
        sta notes+1
@main:  stz job
        lda ent+3
        pha
        ldx #1
        jsr some
        pla
        sta W2
        sec
        lda ent
        sbc W2
        sta more_
@p:     lda W2                          ; over those that have values
        beq each_
        dec W2
        lda #6
        jsr skip_
        bra @p
note5:  lda base                        ; (base twice over the two halves)
        ldx base+1
note:   pha                             ; AX to the seven bytes at HB, from Y on
        tya
        clc
        adc HB
        sta P1
        lda HB+1
        adc #0
        sta P1+1
        pla
        jmp nput
noted:  tya                             ; and back
        clc
        adc notes
        sta P1
        lda notes+1
        adc #0
        sta P1+1
        jmp nget
h_leave: pha                            ; it ends.  AX stays
        lda HX
        pha
        ldy #2
        jsr noted
        sta tb
        stx tb+1
        ldy #4
        jsr noted
        sta tb+2
        ldy #5
        jsr noted
        sta base
        stx base+1
        ldy #0
        jsr noted
        sta notes
        stx notes+1
        lda #1
        jsr each
        plx
        pla
        rts
h_unwind: sta wh                        ; until AX is the innermost one again: raise led out of the others
        stx wh+1
@a:     lda notes
        cmp wh
        bne @b
        lda notes+1
        cmp wh+1
        beq @r
@b:     jsr h_leave
        bra @a
@r:     rts
h_rec:  sta base                        ; the record at AX, its table R;  L: the job.  AX stays
        stx base+1
        jsr rtab
        lda L
        jsr each
basead: lda base
        ldx base+1
        rts
rtab:   lda R
        ldx R+1
        stx HX
        jmp settab
h_rasg: sta base                        ; AX becomes the value of the record at R, L bytes;  T: its table
        stx base+1
        sta wh
        stx wh+1
        lda T
        ldx T+1
        stx HX
        jsr settab
        lda tb
        pha
        lda tb+1
        pha
        lda tb+2
        pha
        lda #2                          ; (first one more, for it may be the same one)
        jsr each
        pla
        sta tb+2
        pla
        sta tb+1
        pla
        sta tb
        lda R
        sta base
        lda R+1
        sta base+1
        lda #1
        jsr each
        ldx #0
        lda wh
        ldy wh+1
        jsr near
        ldx #3
        lda R
        ldy R+1
        jsr near
        lda L
        ldy L+1
        jmp many
h_class: sta classes                    ; the list of all classes that have texts:  the next one, the class's own table, and one as above
        stx classes+1
        rts
h_obj:  sta base                        ; the object AX goes away: its texts.  AX stays
        sta P1
        stx base+1
        stx P1+1
        lda base                        ; (as a record it begins there too)
@up:    jsr nget                        ; what its class has, and what it has from the ancestors
        sta keep
        stx keep+1
        cpx #0
        beq basead
        lda classes
        ldx classes+1
@next:  cpx #0
        beq @none
        stx HX
        jsr settab
        ldx #4
        jsr some
        lda ent+2
        cmp keep
        bne @no
        lda ent+3
        cmp keep+1
        bne @no
        lda #1
        jsr each
        bra @none
@no:    lda ent
        ldx ent+1
        bra @next
@none:  lda keep
        sta P1
        lda keep+1
        sta P1+1
        bra @up

; ---- arrays that can grow ----
; A thing in one is named by four bytes of the program's: the piece, and how far behind the piece's first eight bytes it begins (so at least 8).
whole:  lda hdr+6                       ; all things of the piece fp, whose header was read
        sta fn
        lda hdr+7
        sta fn+1
        lda #8
        sta fo
        stz fo+1
        lda fp
        ldy fp+1
about:  ldx #0                          ; ext: the eight more bytes of the piece AY
        jsr data
        ldx #3
        lda #<ext
        ldy #>ext
        jsr here_
        lda #8
        jmp count1
; fn things of the piece fp, from fo on: A 1, let go what is in them;  2: one more has it.  ext is that piece's
things: sta fjob
        lda ext+2
        ora ext+3
        ora ext+4
        bne @do
@r:     rts
@do:    lda fn
        ora fn+1
        beq @r
        lda ext+2                       ; the table
        sta ftb
        lda ext+3
        sta ftb+1
        lda ext+4
        sta ftb+2
        ldx #1
        jsr fsome
        lda fent
        sta fleft
@entry: ldx #6
        jsr fsome
        clc
        lda fo
        adc fent
        sta fat
        lda fo+1
        adc fent+1
        sta fat+1
@one:   lda fp
        ldy fp+1
        ldx #0
        jsr data
        lda fat
        ldy fat+1
        ldx #0
        jsr plus
        ldx #3
        lda #<two2
        ldy #>two2
        jsr here_
        lda #2
        jsr count1
        ldy two2+1
        beq @n
        lda fjob
        lsr
        lda two2
        bcc @dup
        jsr drop
        bra @n
@dup:   sty HX
        jsr h_dup
@n:     clc
        lda fat
        adc fent+4
        sta fat
        lda fat+1
        adc fent+5
        sta fat+1
        lda fent+2
        bne @l
        dec fent+3
@l:     dec fent+2
        lda fent+2
        ora fent+3
        bne @one
        dec fleft
        bne @entry
        clc
        lda fo
        adc ext
        sta fo
        lda fo+1
        adc ext+1
        sta fo+1
        lda fn
        bne @m
        dec fn+1
@m:     dec fn
        bra @do
fsome:  phx
        lda ftb
        sta HS
        lda ftb+1
        sta HS+1
        lda ftb+2
        sta HS+2
        ldx #3
        lda #<fent
        ldy #>fent
        jsr here_
        pla
        pha
        jsr count1
        pla
        clc
        adc ftb
        sta ftb
        bcc @r
        inc ftb+1
        bne @r
        inc ftb+2
@r:     rts
fp:     .word 0
fn:     .word 0
fo:     .word 0
fat:    .word 0
fent:   .res 6
ftb:    .res 3
fjob:   .byte 0
fleft:  .byte 0
ext:    .res 8
two2:   .res 2
dying:  .word 0
busy:   .byte 0
acount: .word 0

times_: sta $DE00                       ; AX * L: AY, carry: too large
        stx $DE01
        lda L
        sta $DE02
        lda L+1
        sta $DE03
        lda $DE12
        ora $DE13
        cmp #1
        lda $DE10
        ldy $DE11
        rts
h_alen: sta HA                          ; how many things the array AX has.  L: 1 it goes away
        ldy HX
        sty HA+1
        jsr lenof
        cpy #0
        lda HA+1
        beq @no
        lda hdr+6
        ldx hdr+7
        bra @a
@no:    tax
@a:     jmp len_
h_aset: cpx #0                          ; the array in the variable at R has AX things of L bytes each now, T: their table, 0: none
        bmi bad_
        sta acount
        stx acount+1
        jsr times_
        bcs big_
        adc #8
        sta HL
        tya
        adc #0
        sta HL+1
        bcs big_
        jsr rget
        sta HA
        stx HA+1
        lda acount
        ora acount+1
        bne aset2
        stz HC
        stz HC+1
        jmp put
big_:   jmp full
bad_:   lda #$90
        jmp rterror
aset2:  jsr class
        bcs big_
        lda #8                          ; HM: so much of it was there
        sta HM
        stz HM+1
        stz hdr+2
        ldy HA+1
        beq @new
        lda HA
        jsr gethdr
        jsr class                       ; (it fits: that was asked before)
        cpx hdr
        bne @new
        lda hdr+2
        dec a
        ora hdr+3
        bne @new
        jsr less                        ; it stays where it is
        lda HA
        sta HC
        ldy HA+1
        sty HC+1
        jsr gethdr
        jsr had_
        bra @head
@new:   jsr alloc
        lda HA+1
        beq @first
        lda HA
        ldy HA+1
        jsr gethdr
        jsr had_
        jsr both_to
        lda HA                          ; those that are in both have one more who has them
        ldy HA+1
        jsr gethdr
        lda acount
        cmp hdr+6
        lda acount+1
        sbc hdr+7
        bcs @f
        lda acount
        sta hdr+6
        lda acount+1
        sta hdr+7
@f:     lda HA
        sta fp
        lda HA+1
        sta fp+1
        jsr whole
        lda #2
        jsr things
        bra @known
@first: ldx #0                          ; what is known about its things
        lda L
        sta ext
        lda L+1
        sta ext+1
        stz ext+2
        stz ext+3
        stz ext+4
        ldy T+1
        beq @g
        lda T
        jsr near
        ldx #2
@h:     lda HS,x
        sta ext+2,x
        dex
        bpl @h
@g:     lda HC
        ldy HC+1
        ldx #3
        jsr data
        ldx #0
        lda #<ext
        ldy #>ext
        jsr here_
        lda #8
        jsr count1
@known: lda HC
        ldy HC+1
        jsr gethdr
@head:  lda #1
        sta hdr+1
        lda HL
        sta hdr+4
        lda HL+1
        sta hdr+5
        lda acount
        sta hdr+6
        lda acount+1
        sta hdr+7
        lda HC
        ldy HC+1
        jsr puthdr
        jsr zeros
        lda HC+1
        cmp HA+1
        bne @put
        lda HC
        cmp HA
        beq @r
@put:   jmp put
@r:     rts
had_:   lda hdr+4                       ; HM: the bytes it had
        sta HM
        lda hdr+5
        sta HM+1
        rts
both_to: lda HM                         ; as many bytes as both have, from HA to HC
        cmp HL
        lda HM+1
        sbc HL+1
        bcc @a
        lda HL
        sta HM
        lda HL+1
        sta HM+1
@a:     lda HA
        ldy HA+1
        ldx #0
        jsr data
        lda HC
        ldy HC+1
        ldx #3
        jsr data
        lda HM
        ldy HM+1
        jmp many
less:   sec                             ; those things of the piece HA from the number acount on go, if it had more
        lda hdr+6
        sbc acount
        sta fn
        lda hdr+7
        sbc acount+1
        sta fn+1
        bcc @r
        lda HL
        sta fo
        lda HL+1
        sta fo+1
        lda HA
        sta fp
        ldy HA+1
        sty fp+1
        jsr about
        inc busy                        ; (arrays in them wait until all are looked at)
        lda #1
        jsr things
        stz busy
        jmp reap
@r:     rts
zeros:  lda HM                          ; the bytes of the piece HC from HM to HL become 0: 16 first, and then each time as many as there are already
        sta zfrom
        lda HM+1
        sta zfrom+1
        sec
        lda HL
        sbc HM
        sta fat
        lda HL+1
        sbc HM+1
        sta fat+1
        bcc @r
        lda #16
        sta fent
        stz fent+1
        ldx #0
        lda #<nothing
        ldy #>nothing
        jsr here_
@a:     lda fat                         ; fat: how many are left;  fent: how many now
        ora fat+1
        beq @r
        lda fat
        cmp fent
        lda fat+1
        sbc fent+1
        bcs @b
        lda fat
        sta fent
        lda fat+1
        sta fent+1
@b:     lda HC                          ; to HL - fat
        ldy HC+1
        ldx #3
        jsr data
        sec
        lda HL
        sbc fat
        pha
        lda HL+1
        sbc fat+1
        tay
        pla
        ldx #3
        jsr plus
        lda fent
        ldy fent+1
        jsr many
        sec
        lda fat
        sbc fent
        sta fat
        lda fat+1
        sbc fent+1
        sta fat+1
        sec                             ; so many are 0 now: HL - fat - zfrom
        lda HL
        sbc fat
        tax
        lda HL+1
        sbc fat+1
        tay
        txa
        sec
        sbc zfrom
        sta fent
        tya
        sbc zfrom+1
        sta fent+1
        lda HC
        ldy HC+1
        ldx #0
        jsr data
        lda zfrom
        ldy zfrom+1
        ldx #0
        jsr plus
        bra @a
@r:     rts
zfrom:  .word 0
nothing: .res 16
; the thing number AX of the array R, whose things have L bytes: HA, HM its place.  The four bytes for it are at T
h_idx:  jsr which
        lda T
        ldy T+1
        sta P1
        sty P1+1
        lda HA
        ldx HA+1
        jsr nput
        clc
        lda T
        adc #2
        sta P1
        lda T+1
        adc #0
        sta P1+1
        lda HM
        ldx HM+1
        jmp nput
which:  pha
        phx
        ldy R+1
        beq @bad
        sty HA+1
        lda R
        sta HA
        jsr gethdr
        plx
        pla
        cmp hdr+6
        pha
        txa
        sbc hdr+7
        pla
        bcs bad2
        jsr times_
        adc #8                          ; (carry is not set)
        sta HM
        tya
        adc #0
        sta HM+1
        rts
@bad:   plx
        pla
bad2:   jmp bad_
; HS or HD (X: 0, 3): the thing at R, T bytes further on, of which L bytes are wanted
thing:  phx
        jsr rget
        sta HA
        stx HA+1
        clc
        lda R
        adc #2
        sta P1
        lda R+1
        adc #0
        sta P1+1
        jsr nget
        clc
        adc T
        sta HM
        txa
        adc T+1
        sta HM+1
        ldy HA+1
        lda HA
        jsr gethdr                      ; is it still there?
        lda hdr
        bmi bad2
        clc
        lda HM
        adc L
        tax
        lda HM+1
        adc L+1
        bcs bad2
        tay
        cpx hdr+4
        sbc hdr+5
        bcc @ok
        cpx hdr+4
        bne bad2
        cpy hdr+5
        bne bad2
@ok:    plx
        phx
        lda HA
        ldy HA+1
        jsr data
        plx
        lda HM
        ldy HM+1
        jmp plus
h_at:   jsr which                       ; one or two bytes: the value itself
        ldx #0
        jsr spot
        bra val
h_val:  ldx #0
        jsr thing
val:    stz two2+1
        ldx #3
        lda #<two2
        ldy #>two2
        jsr here_
        lda L
        jsr count1
        lda two2
        ldx two2+1
        rts
h_vput: sta two2                        ; and it gets the value AX
        lda HX
        sta two2+1
        ldx #3
        jsr thing
vput:   ldx #0
        lda #<two2
        ldy #>two2
        jsr here_
        lda L
        jmp count1
h_xset: pha                             ; a text or an array: the old one goes
        lda HX
        pha
        jsr h_val
        sta wo
        stx wo+1
        pla
        sta two2+1
        pla
        sta two2
        ldx #3
        jsr thing
        jsr vput
        lda wo
        ldy wo+1
        jmp drop
h_get:  sta wo                          ; its L bytes to AX
        stx wo+1
        ldx #0
        jsr thing
        ldx #3
        bra over
h_put:  sta wo                          ; and from there
        stx wo+1
        ldx #3
        jsr thing
        ldx #0
over:   lda wo
        ldy wo+1
        jsr near
        lda L
        ldy L+1
        jmp many
h_take: jsr h_get                       ; the same, and nothing is left there
        lda L                           ; (it lies in the piece HA from HM on)
        clc
        adc HM
        sta HL
        lda L+1
        adc HM+1
        sta HL+1
        lda HA
        sta HC
        lda HA+1
        sta HC+1
        jmp zeros
h_step: pha                             ; the thing at R, AX bytes further on: those four bytes at T
        phx
        jsr rget
        pha
        phx
        inc R
        bne @a
        inc R+1
@a:     inc R
        bne @b
        inc R+1
@b:     jsr rget
        sta HM
        stx HM+1
        lda T
        ldy T+1
        sta R
        sty R+1
        plx
        pla
        jsr rput
        inc R
        bne @c
        inc R+1
@c:     inc R
        bne @d
        inc R+1
@d:     plx
        pla
        clc
        adc HM
        pha
        txa
        adc HM+1
        tax
        pla
        jmp rput
; AX things of the array R from the number L on, as a new one.  R goes away
h_slice: jsr @do
        lda HC
        pha
        lda HC+1
        pha
        lda R
        ldy R+1
        jsr drop
        plx
        pla
        rts
@none:  stz HC
        stz HC+1
        rts
@do:    ldy R+1
        beq @none
        cpx #0
        bmi @none
        sta HN
        stx HN+1
        lda L+1                         ; before the first: from the first on
        bpl @p
        stz L
        stz L+1
@p:     lda R
        sty HA+1
        sta HA
        jsr @keep
        sec
        lda hdr+6
        sbc L
        tax
        lda hdr+7
        sbc L+1
        bcc @none
        cmp acount+1
        bcc @cut
        bne @go
        cpx acount
        bcs @go
@cut:   sta acount+1
        stx acount
@go:    lda acount
        ora acount+1
        beq @none
        lda HA
        ldy HA+1
        jsr about
        lda L                           ; fo: where the first is
        ldx L+1
        pha
        lda ext
        sta L
        lda ext+1
        sta L+1
        pla
        jsr times_
        adc #8
        sta fo
        tya
        adc #0
        sta fo+1
        lda acount
        ldx acount+1
        jsr times_
        adc #8
        sta HL
        tya
        adc #0
        sta HL+1
        jsr alloc
        lda #1
        sta hdr+1
        lda acount
        sta hdr+6
        sta fn
        lda acount+1
        sta hdr+7
        sta fn+1
        lda HC
        ldy HC+1
        jsr puthdr
        lda HC
        ldy HC+1
        ldx #3
        jsr data
        ldx #0
        lda #<ext
        ldy #>ext
        jsr here_
        lda #8
        jsr count1
        lda HA
        ldy HA+1
        ldx #0
        jsr data
        lda fo
        ldy fo+1
        ldx #0
        jsr plus
        lda HC
        ldy HC+1
        ldx #3
        jsr data
        lda #8
        ldy #0
        ldx #3
        jsr plus
        sec
        lda HL
        sbc #8
        pha
        lda HL+1
        sbc #0
        tay
        pla
        jsr many
        lda HA
        sta fp
        lda HA+1
        sta fp+1
        lda #2
        jmp things
@keep:  lda HN
        sta acount
        lda HN+1
        sta acount+1
        lda HA
        jmp gethdr

; ---- several arrays, or a piece of one ----
; AX and R as one new array.  L: 1 the first is in no variable and goes away, 2 the second
h_join: sta ja
        lda HX
        sta ja+1
        lda R
        sta jb
        lda R+1
        sta jb+1
        lda L
        sta jf
        lda jb+1
        bne @b
        lsr jf                          ; nothing comes behind it
        lda ja
        ldx ja+1
@one:   stx HX
        bcs @r
        jmp h_dup
@r:     rts
@b:     lda ja+1
        bne @both
        lsr jf
        lsr jf
        lda jb
        ldx jb+1
        bra @one
@both:  lda R
        pha
        lda R+1
        pha
        lda ja
        ldx ja+1
        sta jvar
        stx jvar+1
        stx HX
        lda jf
        lsr
        lda ja
        bcs @mine
        jsr h_dup
@mine:  lda #<jvar
        sta R
        lda #>jvar
        sta R+1
        lda jb
        ldy jb+1
        jsr gethdr
        lda hdr+6
        sta jn
        lda hdr+7
        sta jn+1
        lda ja
        ldy ja+1
        jsr gethdr
        lda hdr+6
        sta jm
        lda hdr+7
        sta jm+1
        jsr size_
        clc
        lda jm
        adc jn
        pha
        lda jm+1
        adc jn+1
        tax
        pla
        jsr h_aset
        lda jm                          ; and what the second one has
        ldx jm+1
        jsr times_
        adc #8
        sta jm
        tya
        adc #0
        sta jm+1
        lda jb
        ldy jb+1
        ldx #0
        jsr data
        lda #8
        ldy #0
        ldx #0
        jsr plus
        lda jvar
        ldy jvar+1
        ldx #3
        jsr data
        lda jm
        ldy jm+1
        ldx #3
        jsr plus
        lda jn
        ldx jn+1
        jsr times_
        jsr many
        lda jvar
        sta fp
        ldy jvar+1
        sty fp+1
        jsr about
        lda jm
        sta fo
        lda jm+1
        sta fo+1
        lda jn
        sta fn
        lda jn+1
        sta fn+1
        lda #2
        jsr things
        lda jf
        and #2
        beq @k
        lda jb
        ldy jb+1
        jsr drop
@k:     pla
        sta R+1
        pla
        sta R
        lda jvar
        ldx jvar+1
        rts
size_:  lda ja                          ; L: how large one thing of ja is
        ldy ja+1
        jsr about
        lda ext
        sta L
        lda ext+1
        sta L+1
        rts
; the variable at R loses AX things from the number L on
h_dela: sta jn
        stx jn+1
        jsr rget
        sta ja
        stx ja+1
        tay
        cpx #0
        beq @r
        lda jn+1
        bmi @r
        ora jn
        beq @r
        lda L+1
        bmi @r
        lda L
        sta ji
        lda L+1
        sta ji+1
        lda ja
        ldy ja+1
        jsr gethdr
        lda ji
        cmp hdr+6
        lda ji+1
        sbc hdr+7
        bcs @r
        clc
        lda ji
        adc jn
        sta jn
        lda ji+1
        adc jn+1
        sta jn+1
        jsr behind_it
        jmp tail_on
@r:     rts
; the array T, which is in no variable, goes into the one at R before the number AX
h_insa: sta ji
        stx ji+1
        jsr rget
        sta ja
        stx ja+1
        cpx #0
        bne @a
        lda T                           ; but no other variable has the same array then
        sta ja
        ldx T+1
        stx ja+1
        jsr rput
        lda ja
        ldy ja+1
        beq @none
        jsr gethdr
        lda hdr+6
        pha
        lda hdr+7
        pha
        jsr size_
        plx
        pla
        jmp h_aset
@none:  rts
@a:     tay
        lda ja
        ldy ja+1
        jsr gethdr
        lda ji+1
        bpl @b
        stz ji
        stz ji+1
@b:     lda hdr+6
        cmp ji
        lda hdr+7
        sbc ji+1
        bcs @c
        lda hdr+6
        sta ji
        lda hdr+7
        sta ji+1
@c:     lda ji
        sta jn
        lda ji+1
        sta jn+1
        jsr behind_it
        lda jt
        pha
        lda jt+1
        pha
        lda T
        sta jt
        lda T+1
        sta jt+1
        jsr tail_on
        pla
        sta jt+1
        pla
        sta jt
tail_on: jsr rget                       ; the array jt comes behind what the variable at R has
        stx HX
        pha
        lda R
        pha
        lda R+1
        pha
        lda jt
        sta R
        lda jt+1
        sta R+1
        lda #3
        sta L
        ply
        sty jr+1
        ply
        sty jr
        pla
        jsr h_join
        ldy jr
        sty R
        ldy jr+1
        sty R+1
        jmp rput
behind_it: lda ja                       ; jt: what ja has from the number jn on;  and the variable at R keeps ji things
        ldx ja+1
        stx HX
        jsr h_dup
        jsr size_
        lda L
        pha
        lda L+1
        pha
        lda R
        pha
        lda R+1
        pha
        lda ja
        sta R
        lda ja+1
        sta R+1
        lda jn
        sta L
        lda jn+1
        sta L+1
        lda #$FF
        ldx #$7F
        jsr h_slice
        sta jt
        stx jt+1
        pla
        sta R+1
        pla
        sta R
        pla
        sta L+1
        pla
        sta L
        lda ji
        ldx ji+1
        jmp h_aset
ja:     .word 0
jb:     .word 0
ji:     .word 0
jm:     .word 0
jn:     .word 0
jr:     .word 0
jt:     .word 0
jf:     .byte 0
; ---- an array in the program's own memory, for a while ----
h_bytes: ldy HX                         ; AX: how many bytes its things have, and one more
        beq @no
        jsr gethdr
        sec
        lda hdr+4
        sbc #7
        pha
        lda hdr+5
        sbc #0
        tax
        pla
        rts
@no:    lda #1
        ldx #0
        rts
h_out:  jsr there                       ; the things of the array R to AX
        bcc @r
        ldx #0
        jsr inner
        ldx #3
        lda wo
        ldy wo+1
        jsr near
        jmp xfer
@r:     rts
h_back: jsr there                       ; and from there
        bcc @r
        ldx #3
        jsr inner
        ldx #0
        lda wo
        ldy wo+1
        jsr near
        jmp xfer
@r:     rts
there:  sta wo                          ; carry: HN bytes are to go
        stx wo+1
        lda R
        ldy R+1
        clc
        beq @r
        jsr gethdr
        sec
        lda hdr+4
        sbc #8
        sta HN
        lda hdr+5
        sbc #0
        sta HN+1
        sec
@r:     rts
inner:  phx
        lda R
        ldy R+1
        jsr data
        plx
        lda #8
        ldy #0
        jmp plus

h_avail: stz LH                         ; how much is free, four bytes in hand
        stz LH+1
        stz LH+2
        stz LH+3
        lda hp_ready
        bne @a
        jsr setup
@a:     ldx #5
@size:  stx cl
        txa
        asl
        tay
        lda heads,y
        ldx heads+1,y
@one:   cpx #0
        beq @next
        pha
        phx
        ldx cl
        lda bitl-5,x                    ; 32 of these are one byte in the next place, less three bits
        sta HD
        lda bith-5,x
        sta HD+1
        stz HD+2
        ldy #5
@b:     asl HD
        rol HD+1
        rol HD+2
        dey
        bne @b
        clc
        lda LH
        adc HD
        sta LH
        lda LH+1
        adc HD+1
        sta LH+1
        lda LH+2
        adc HD+2
        sta LH+2
        ply
        pla
        jsr gethdr
        lda hdr+4
        ldx hdr+5
        bra @one
@next:  ldx cl
        inx
        cpx #20
        bne @size
        rts
; ---- unicodestring ----  an array that can grow of letters of two bytes.  Forge's letters: up to 191 the number is the same, from 192 on stand the 64 of $0410 on
uplace: ldx #0                          ; HS: the letters of the array ua from the number W2 on
        lda ua
        ldy ua+1
uplace_: phx                            ; or X 3: HD, of the array AY
        jsr data
        plx
        lda #8
        ldy #0
        jsr plus
        lda W2
        ldy W2+1
        jsr plus
        lda W2
        ldy W2+1
        jmp plus
upart:  sec                             ; HT: how many come now, 32 at most of the un - W2.  Z: none
        lda un
        sbc W2
        tax
        lda un+1
        sbc W2+1
        bne @a
        cpx #33
        bcc @b
@a:     ldx #32
@b:     stx HT
        cpx #0
        rts
unext:  clc
        lda W2
        adc HT
        sta W2
        bcc @r
        inc W2+1
@r:     rts
ubegin: sta ua
        lda HX
        sta ua+1
        lda L
        sta uf
        lda R
        sta ur
        lda R+1
        sta ur+1
        stz W2
        stz W2+1
        rts
uend:   lda uf                          ; what it was made of goes, if nobody has it;  R as before
        lsr
        bcc @a
        lda ua
        ldy ua+1
        jsr drop
@a:     lda ur
        sta R
        lda ur+1
        sta R+1
        rts
; AX things in a new array of letters, jvar
unew:   pha
        phx
        stz jvar
        stz jvar+1
        lda #<jvar
        sta R
        lda #>jvar
        sta R+1
        lda #2
        sta L
        stz L+1
        stz T
        stz T+1
        plx
        pla
        jsr h_aset
uzero:  stz W2
        stz W2+1
        rts
h_a2u:  jsr ubegin                      ; the text AX as a unicodestring.  L 1: nobody has the text.  R stays
        lda ua
        ldy ua+1
        jsr lenof
        sta un
        stx un+1
        jsr unew
@loop:  jsr upart
        beq @end
        lda ua
        ldy ua+1
        ldx #<bufa
        jsr piecew
        ldx #0
        ldy #0
@c:     lda bufa,x
        jsr uwide
        sta bufb,y
        iny
        lda HM
        sta bufb,y
        iny
        inx
        cpx HT
        bne @c
        ldx #3
        lda jvar
        ldy jvar+1
        jsr uplace_
        ldx #0
        lda #<bufb
        ldy #>bufb
        jsr here_
        lda HT
        asl
        jsr count1
        jsr unext
        bra @loop
@end:   jsr uend
        lda jvar
        ldx jvar+1
        rts
uwide:  stz HM                          ; the letter A of Forge's: A, HM
        cmp #192
        bcc @r
        sbc #176
        pha
        lda #4
        sta HM
        pla
@r:     rts
h_c2w:  jsr uwide                        ; the same: AX
        ldx HM
        rts
h_w2u:  sta un                          ; the one letter AX as a unicodestring.  R stays
        lda HX
        sta un+1
        jsr ubegin
        lda un
        pha
        lda un+1
        pha
        lda #1
        ldx #0
        stz uf
        jsr unew
        pla
        sta bufb+1
        pla
        sta bufb
        ldx #3
        lda jvar
        ldy jvar+1
        jsr uplace_
        ldx #0
        lda #<bufb
        ldy #>bufb
        jsr here_
        lda #2
        jsr count1
        jsr uend
        lda jvar
        ldx jvar+1
        rts
h_u2a:  jsr ubegin                      ; and back: what Forge has no letter for becomes a "?"
        lda ua
        ldy ua+1
        beq @none
        jsr gethdr
        lda hdr+6
        sta un
        sta HL
        lda hdr+7
        sta un+1
        sta HL+1
        jsr alloc
        jsr uzero
        lda HC
        sta uc
        lda HC+1
        sta uc+1
@loop:  jsr upart
        beq @end
        jsr uplace
        ldx #3
        lda #<bufb
        ldy #>bufb
        jsr here_
        lda HT
        asl
        jsr count1
        ldx #0
        ldy #0
@c:     lda bufb+1,y
        beq @low
        cmp #4
        bne @not
        lda bufb,y
        cmp #$10
        bcc @not
        cmp #$50
        bcs @not
        adc #176
        bra @put
@low:   lda bufb,y
        cmp #192
        bcc @put
@not:   lda #'?'
@put:   sta bufa,x
        iny
        iny
        inx
        cpx HT
        bne @c
        lda uc
        ldy uc+1
        ldx #3
        jsr data
        ldx #3
        lda W2
        ldy W2+1
        jsr plus
        ldx #0
        lda #<bufa
        ldy #>bufa
        jsr here_
        lda HT
        jsr count1
        jsr unext
        bra @loop
@none:  stz uc
        stz uc+1
@end:   jsr uend
        lda uc
        ldx uc+1
        rts
h_ucmp: inc wide_                       ; like h_cmp
        jsr h_cmp
        stz wide_
        rts
h_own:  jsr rget                        ; the array of letters in the variable at R belongs to no other one from now on
        tay
        txa
        beq @r
        phy
        txa
        tay
        pla
        jsr gethdr
        lda #2
        sta L
        stz L+1
        stz T
        stz T+1
        lda hdr+6
        ldx hdr+7
        jmp h_aset
@r:     rts
h_upos: jsr ubegin                      ; where AX stands in R, from 1, or 0.  L: as for h_cmp
        lda ua
        ldy ua+1
        beq @zero
        jsr gethdr
        lda hdr+6
        sta uc
        lda hdr+7
        sta uc+1
        ldy ur+1
        beq @zero
        lda ur
        jsr gethdr
        sec                             ; un: how many places there are to try
        lda hdr+6
        sbc uc
        sta un
        lda hdr+7
        sbc uc+1
        sta un+1
        bcc @zero
        inc un
        bne @a
        inc un+1
@a:     stz W2
        stz W2+1
        jsr uplace                      ; the first letter
        lda #<uw
        ldy #>uw
        jsr @two
        stz uk
        stz uk+1
@next:  lda uk
        sta W2
        lda uk+1
        sta W2+1
        ldx #0
        lda ur
        ldy ur+1
        jsr uplace_
        lda #<bufb
        ldy #>bufb
        jsr @two
        lda bufb
        cmp uw
        bne @not
        lda bufb+1
        cmp uw+1
        bne @not
        lda ur+1                        ; it may be here
        sta HX
        lda ur
        jsr h_dup
        lda uk
        sta L
        lda uk+1
        sta L+1
        lda ur
        sta R
        lda ur+1
        sta R+1
        lda uc
        ldx uc+1
        jsr h_slice
        stx HX
        ldy ua
        sty R
        ldy ua+1
        sty R+1
        ldy #1
        sty L
        jsr h_ucmp
        cmp #0
        beq @is
@not:   inc uk
        bne @b
        inc uk+1
@b:     lda uk
        cmp un
        bne @next
        lda uk+1
        cmp un+1
        bne @next
@zero:  stz uk
        stz uk+1
        bra @end
@is:    inc uk
        bne @end
        inc uk+1
@end:   jsr uend
        lda uf
        and #2
        beq @r
        lda ur
        ldy ur+1
        jsr drop
@r:     lda uk
        ldx uk+1
        rts
@two:   ldx #3
        jsr here_
        lda #2
        jmp count1
heap_end:
