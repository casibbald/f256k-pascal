# Takes away files that one does not need, one after the other, and asks each time.     sh clean.sh *.log
# It needs tools.sh beside it

. ./tools.sh
for file in "$@"; do
  if [ -f "$file" ]; then
    if yes_or_no "Away with $file?" < /dev/tty; then rm "$file"; fi
  fi
done
