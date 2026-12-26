program Calculator;
var
  a, b: real;
  op: char;
  line: string[30];
  p, wrong1, wrong2: integer;
begin
  writeln('Type sums like 12*3.5, or stop');
  readln(line);
  while line <> 'stop' do
  begin
    p := pos('+', line) + pos('*', line) + pos('/', line);
    if p = 0 then p := pos('-', line);
    if p = 0 then writeln('What?')
    else
    begin
      op := line[p];
      val(copy(line, 1, p - 1), a, wrong1);
      val(copy(line, p + 1, 30), b, wrong2);
      if wrong1 + wrong2 > 0 then writeln('That is no number.')
      else
        case op of
          '+': writeln(a + b:0:4);
          '-': writeln(a - b:0:4);
          '*': writeln(a * b:0:4);
          '/': if b = 0 then writeln('Not by zero!') else writeln(a / b:0:4)
        end
    end;
    readln(line)
  end
end.
