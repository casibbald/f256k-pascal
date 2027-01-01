{$BARE}
{$CODE $2000,$21FF} {$DATA $2200,$22FF} {$STACK $2400,$27FF}
program Loader;
{ What the K2's present kernel starts.  Block 7 is in its use while it reads the card, so our kernel was put into block 40.  When nobody can interrupt any more,
  this copies it to its place and goes there }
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
    lda #40
    sta $000D
    lda $80
    sta $0000
    stz $0001
    ldx #$20
    ldy #0
@copy:
    lda $A000,y
    sta $E000,y
    iny
    bne @copy
    inc @copy + 2
    inc @copy + 5
    dex
    bne @copy
    jmp $E000
  end
end.
