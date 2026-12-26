program Roman;
var
  n: integer;

procedure Put(n: integer);
  procedure Part(value: integer; a, b: char);
  begin
    while n >= value do
    begin
      write(a);
      if b <> ' ' then write(b);
      n := n - value
    end
  end;
begin
  write(n:5, ' ');
  Part(1000, 'M', ' ');
  Part(900, 'C', 'M');
  Part(500, 'D', ' ');
  Part(400, 'C', 'D');
  Part(100, 'C', ' ');
  Part(90, 'X', 'C');
  Part(50, 'L', ' ');
  Part(40, 'X', 'L');
  Part(10, 'X', ' ');
  Part(9, 'I', 'X');
  Part(5, 'V', ' ');
  Part(4, 'I', 'V');
  Part(1, 'I', ' ');
  writeln
end;

begin
  for n := 1 to 12 do Put(n);
  Put(1985);
  Put(2026);
  Put(3999)
end.
