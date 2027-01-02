# A notebook in one file.
#     sh notes.sh add milk and bread       writes it down
#     sh notes.sh                          shows all, with numbers
#     sh notes.sh find milk                only those with this word
#     sh notes.sh count                    how many there are

file=notes.txt
what=$1

if [ -z "$what" ]; then
  if [ -f $file ]; then grep -n "" $file; else echo "There are no notes yet."; fi
elif [ "$what" = add ]; then
  shift
  echo "$*" >> $file
elif [ "$what" = find ]; then
  grep -i "$2" $file || echo "Nothing about $2."
elif [ "$what" = count ]; then
  echo "$(wc -l < $file) notes"
else
  echo "add, find, count, or nothing at all"
  exit 2
fi
