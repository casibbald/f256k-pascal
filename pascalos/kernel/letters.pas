unit Letters;
{ Which key gives what.  door.pas puts these tables into the block that everybody sees, for the kernel's code has no room for them: to $EA00 }
{$R-}
interface
const
  k_alt = 53;  k_foenix = 61;  k_left_shift = 15;  k_right_shift = 52;  k_caps = 43;  k_control = 58;  k_stop = 63;  k_down = 64;  k_right = 65;
var
  plain: array[0..67] of char absolute $EA00;
  shifted: array[0..67] of char absolute $EA44;
  others: array[0..7] of char absolute $EA88;
  ps2: array[0..127] of byte absolute $EA90;
  which: array[0..16] of byte absolute $EB10;
  raws: array[0..15] of byte absolute $EB21;
  befores: array[0..15] of byte absolute $EB31;
procedure letters_there;

implementation
procedure letters_there;
const
  { line by line.  Arrows are 2, 6, 16 and 14, as with the kernel before;  F1 to F8 from 129 on }
  x_plain: array[0..67] of char = (
    #8, #13, #2, #135, #129, #131, #133, #16,
    '3', 'w', 'a', '4', 'z', 's', 'e', #0,
    '5', 'r', 'd', '6', 'c', 'f', 't', 'x',
    '7', 'y', 'g', '8', 'b', 'h', 'u', 'v',
    '9', 'i', 'j', '0', 'm', 'k', 'o', 'n',
    '-', 'p', 'l', #0, '.', ';', '[', ',',
    '=', ']', '''', #1, #0, #0, #9, '/',
    '1', #8, #0, '2', ' ', #0, 'q', #3,
    #14, #6, '\', '`');                  { the last two only a PS/2 keyboard has }
  x_shifted: array[0..67] of char = (
    #127, #13, #2, #136, #130, #132, #134, #16,
    '#', 'W', 'A', '$', 'Z', 'S', 'E', #0,
    '%', 'R', 'D', '^', 'C', 'F', 'T', 'X',
    '&', 'Y', 'G', '*', 'B', 'H', 'U', 'V',
    '(', 'I', 'J', ')', 'M', 'K', 'O', 'N',
    '_', 'P', 'L', #0, '>', ':', '{', '<',
    '+', '}', '"', #5, #0, #0, #9, '?',
    '!', #8, #0, '@', ' ', #0, 'Q', #27,
    #14, #6, '|', '~');
  { what the K2's own keyboard has not.  With ALT or the Foenix key }
  x_others: array[0..7] of char = ('-', '|', '/', '\', '''', '`', '=', '~');
  { the numbers of a PS/2 keyboard, and which key of ours that is.  255: none }
  x_ps2: array[0..127] of byte = (
    255, 255, 3, 6, 5, 4, 255, 255,
    255, 255, 255, 255, 255, 54, 67, 255,
    255, 53, 15, 255, 58, 62, 56, 255,
    255, 255, 12, 13, 10, 9, 59, 255,
    255, 20, 23, 18, 14, 11, 8, 255,
    255, 60, 31, 21, 22, 17, 16, 255,
    255, 39, 28, 29, 26, 25, 19, 255,
    255, 255, 36, 34, 30, 24, 27, 255,
    255, 47, 37, 33, 38, 35, 32, 255,
    255, 44, 55, 42, 45, 41, 40, 255,
    255, 255, 50, 255, 46, 48, 255, 255,
    43, 52, 1, 49, 255, 66, 255, 255,
    255, 255, 255, 255, 255, 255, 57, 255,
    255, 255, 255, 2, 51, 255, 255, 255,
    255, 0, 64, 255, 65, 7, 63, 255,
    255, 255, 255, 255, 255, 255, 255, 255);
  x_which: array[0..16] of byte = (0, 57, 1, 2, 7, 51, 54, 63, k_down, k_right, k_left_shift, k_right_shift, k_control, k_alt, k_foenix, k_caps, 255);
  x_raws: array[0..15] of byte = ($92, $92, $94, $B8, $B6, $B3, $93, $95, $B7, $B9, 0, 1, 2, 4, 6, 8);
  x_befores: array[0..15] of byte = (8, 8, 13, 2, 16, 1, 9, 27, 14, 6, 0, 0, 0, 0, 0, 0);
begin
  move(x_plain, plain, 68);
  move(x_shifted, shifted, 68);
  move(x_others, others, 8);
  move(x_ps2, ps2, 128);
  move(x_which, which, 17);
  move(x_raws, raws, 16);
  move(x_befores, befores, 16);
end;
end.
