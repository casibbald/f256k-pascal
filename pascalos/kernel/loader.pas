{$BARE}
{$CODE $A000,$A1FF} {$DATA $A200,$A2FF} {$STACK $A400,$A7FF}
program Loader;
{ What the K2's present kernel starts.  Block 7 is in its use while it reads the card, so our door was put into block 47.  When nobody can interrupt any more, this
  copies it to its place and goes there.  The rest of the kernel lies at its place already, in the blocks from 1 on }
begin
  asm
    sei
    lda $0000                           { the table that is in use becomes the one that can be changed }
    and #3
    sta $80
    asl
    asl
    asl
    asl
    ora $80
    ora #$80
    sta $0000
    lda #7
    sta $000F
    lda #47
    sta $000C
    ldx #$20
    ldy #0
@copy:
    lda $8000,y
    sta $E000,y
    iny
    bne @copy
    inc @copy + 2
    inc @copy + 5
    dex
    bne @copy
    lda #4
    sta $000C
    lda $80
    sta $0000
    jmp $E000
  end
end.
