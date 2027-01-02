# Copies the files of a folder into a new one.      sh backup.sh /Documents
# The new one is called backup-1, or backup-2 when there is a 1 already, and so on

from=$1
if [ ! -d "$from" ]; then
  echo "Which folder?  sh backup.sh /Documents"
  exit 1
fi

n=1
while [ -e backup-$n ]; do n=$((n + 1)); done
to=backup-$n
mkdir $to

done=0
for file in "$from"/*; do
  if [ -f "$file" ]; then
    if cp "$file" $to; then done=$((done + 1)); fi
  fi
done
echo "$done files are in $to now."
