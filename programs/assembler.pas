program Assembler;
{ the processor's own instructions, in the middle of a program }
var
  letters: string;
  sum: integer;
  i: integer;

procedure Upper(n: byte);     { the first n letters of letters }
begin
  asm
        ldy #n
        lda (bp),y            { a parameter, by its place in the frame }
        tax
        beq @done
  @next:
        lda letters,x
        cmp #'a'
        bcc @keep
        cmp #'z' + 1
        bcs @keep
        and #$DF
        sta letters,x
  @keep:
        dex
        bne @next
  @done:
  end
end;

begin
  letters := 'pascal and assembler';
  Upper(length(letters));
  writeln(letters);
  sum := 0;
  asm
        ldx #100              { 1 + 2 + 3 ... + 100 }
  @add: txa
        clc
        adc sum
        sta sum
        bcc @on
        inc sum + 1
  @on:  dex
        bne @add
  end;
  writeln('1 to 100 make ', sum);
  for i := 1 to 3 do asm asl sum; rol sum + 1 end;
  writeln('8 times that: ', cardinal(word(sum)))
end.
