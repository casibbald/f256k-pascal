# I think of a number from 1 to 20, and you find it.

number=$(random 20)
tries=0
guess=0

echo "I think of a number from 1 to 20."
until [ "$guess" = $number ]; do
  echo -n "Which one is it?  "
  if ! read guess; then
    echo "It was $number."
    exit 1
  fi
  tries=$((tries + 1))
  if [ $guess -lt $number ] 2> /dev/null; then
    echo "It is larger."
  elif [ $guess -gt $number ] 2> /dev/null; then
    echo "It is smaller."
  fi
done
echo "Yes!  You needed $tries."
