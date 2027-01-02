# A times table.     sh table.sh 7

n=$1
if [ -z "$n" ]; then n=7; fi

for i in $(seq 1 10); do
  echo "$i x $n = $((i * n))"
done
