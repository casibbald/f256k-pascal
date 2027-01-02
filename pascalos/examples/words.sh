# Which words are in a text, and how often?         sh words.sh readme.txt
# One word in each line, in order;  then the same ones stand together and can be counted

file=$1
if [ ! -f "$file" ]; then echo "Which file?"; exit 1; fi

before=
n=0
while read line; do
  for word in $line; do echo "$word"; done
done < "$file" | sort | {
  while read word; do
    if [ "$word" = "$before" ]; then
      n=$((n + 1))
    else
      if [ $n -gt 0 ]; then echo "$n $before"; fi
      before=$word
      n=1
    fi
  done
  if [ $n -gt 0 ]; then echo "$n $before"; fi
} | sort -n -r
