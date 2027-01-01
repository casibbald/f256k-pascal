{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$5FFF} {$STACK $6000,$7FFF}
program Hello;
{ A program that lies on the card: tools/make_program.py makes its file }
uses Os;
begin
  print(texts); print('! I am number '); print_number(getpid); print(', and I come from the card.'); new_line;
  quit(42)
end.
