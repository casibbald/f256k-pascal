{$BARE}
{$CODE $2000,$3FFF} {$DATA $4000,$4FFF} {$STACK $5000,$5FFF}
{$B-,R-} {$DEFINE COMMAND}
program Uniq;
{ uniq [file...]: of lines that are the same and follow one another, only the first }
uses Os, Tool;
var s, t: string; first: boolean;
begin
  lines_from(1);
  first := true;
  while next_line(s) do begin if first or (s <> t) then line(s); t := s; first := false end;
  finish(outcome)
end.
