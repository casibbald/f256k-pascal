# Counts down.       sh count.sh 5
# while goes round as long as what stands behind it is true

n=$1
if [ -z "$n" ]; then n=10; fi

while [ $n -gt 0 ]; do
  echo $n
  n=$((n - 1))
done
echo "Lift off!"
