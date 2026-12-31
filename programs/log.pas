unit Log;
{ Belongs to use_units.pas: two others use it, but it is there only once. }
interface
var lines: integer = 0;
procedure note(const s: string);
implementation
procedure note(const s: string);
begin
  inc(lines);
  writeln(lines, ': ', s)
end;
initialization
  note('log is ready');
end.
