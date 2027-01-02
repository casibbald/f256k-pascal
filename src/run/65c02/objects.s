; objects.s: objects of a class, and mistakes that are caught.
        .export newobj,vcall,freeobj,nodestroy,isobj,tryin,tryout,raise,excobj,excode
;
; An object begins with the address of its class's table:  the table of the ancestor, 0: none;  the bytes of an object;  then the addresses of the virtual
; methods, destroy the first.  (src/compiler/class.c)

newobj: sta P3                          ; AX: the table.  A new object, all zeros but for that: its address
        stx P3+1
        ldy #3
        lda (P3),y
        tax
        dey
        lda (P3),y
        jsr new
        pha
        phx
        sta R
        stx R+1
        lda #0
        jsr fillchar                    ; (new leaves in L how much it took)
        plx
        pla
        sta P1
        stx P1+1
        ldy #1
        lda P3+1
        sta (P1),y
        lda P3
        sta (P1)
        lda P1
        rts

; Y: where in the table the method is;  A: the bytes of the parameters on the stack, the object's address the first of them
vcall:  sta W
        sec
        lda SP
        sbc W
        sta P1
        lda SP+1
        sbc #0
        sta P1+1
        phy
        jsr @at                         ; the object
        beq @nil
        jsr @at                         ; its table
        ply
        lda (P1),y
        tax
        iny
        lda (P1),y
        sta P1+1
        stx P1
        jmp (P1)
@nil:   lda #148
        jmp rterror
@at:    ldy #1                          ; P1 becomes what is there
        lda (P1),y
        tax
        lda (P1)
        sta P1
        stx P1+1
        txa
        rts

freeobj: cpx #0                         ; the object AX, if it is one: its destroy, and then its memory goes back
        beq @r
        pha
        phx
        jsr push2
        lda #2
        ldy #4
        jsr vcall
        plx
        pla
        ldy heap_on
        beq @a
        ldy #H_OBJ
        jsr big
@a:     sta P1
        stx P1+1
        pha
        lda (P1)
        sta P2
        ldy #1
        lda (P1),y
        sta P2+1
        iny
        lda (P2),y
        sta R
        iny
        lda (P2),y
        sta R+1
        pla
        jmp dispose
@r:     rts
nodestroy: sec                          ; a destroy that does nothing
        lda SP
        sbc #2
        sta SP
        bcs @r
        dec SP+1
@r:     rts

isobj:  cpx #0                          ; is AX an object of the class whose table is R, or of one that descends from it?
        beq @no
        sta P1
        stx P1+1
@up:    ldy #1                          ; (from the object to its table, and from there to the ancestor's: both stand at the beginning)
        lda (P1),y
        tax
        lda (P1)
        sta P1
        stx P1+1
        cpx #0
        beq @no
        cpx R+1
        bne @up
        cmp R
        bne @up
        lda #1
        ldx #0
        rts
@no:    lda #0
        tax
        rts

; ---- try ----
; Each try puts a frame on the stack:  the one before (2), where to go on (2), the 65C02's stack, SPILL (2), the block at $A000, DISP, notes (2)
FRAME   = 26
handler: .word 0                        ; the innermost one
excobj: .word 0                         ; what was raised, 0: a mistake of the run-time
excode: .byte 0                         ; and its number
tryin:  sta W                           ; AX: where to go on
        stx W+1
        tsx
        inx
        inx
        stx W2
        ldy #1
        lda handler
        sta (SP)
        lda handler+1
        sta (SP),y
        ldx #0
@a:     iny
        lda W,x                         ; W, W2
        sta (SP),y
        inx
        cpx #3
        bne @a
        iny
        lda SPILL
        sta (SP),y
        iny
        lda SPILL+1
        sta (SP),y
        iny
        lda SLOT5
        sta (SP),y
        ldx #0
@b:     iny
        lda DISP,x
        sta (SP),y
        inx
        cpx #16
        bne @b
        iny
        lda notes
        sta (SP),y
        iny
        lda notes+1
        sta (SP),y
        lda SP
        sta handler
        ldx SP+1
        stx handler+1
        clc
        adc #FRAME
        sta SP
        bcc @r
        inc SP+1
@r:     rts
tryout: lda handler                     ; the innermost one is done
        sta SP
        lda handler+1
        sta SP+1
        lda (SP)
        sta handler
        ldy #1
        lda (SP),y
        sta handler+1
        rts
raise:  ldy handler+1                   ; excobj is what is raised
        bne caught
        lda rt_error_code               ; (again: one of the run-time's)
        bne @u
        lda #149
@u:     jmp rterror
caught: lda rt_error_code
        sta excode
        stz rt_error_code
        stz rt_error_io
        stz iores
        stz OUTSTR
        lda deep                        ; somewhere in far.s
        beq @a
        stz deep
        lda #RUNS_IN
        sta SLOT1
@a:     lda #$80
        sta P3
spilled: lda handler                    ; as long as parts of the 65C02's stack were put aside since then
        sta P1
        lda handler+1
        sta P1+1
        ldy #5
        lda (P1),y
        cmp SPILL
        bne @back
        iny
        lda (P1),y
        cmp SPILL+1
        beq @c
@back:  jmp back
@c:     dey
        dey
        lda (P1),y
        tax
        txs
        jsr tryout
        ldy #7
        lda (SP),y
        sta SLOT5
        ldx #0
@d:     iny
        lda (SP),y
        sta DISP,x
        inx
        cpx #16
        bne @d
        lda heap_on                     ; the texts of the procedures that end here
        beq @e
        iny
        lda (SP),y
        pha
        iny
        lda (SP),y
        tax
        pla
        ldy #H_UNWIND
        jsr big
@e:     ldy #3
        lda (SP),y
        tax
        dey
        lda (SP),y
        sta P1
        stx P1+1
        jmp (P1)
