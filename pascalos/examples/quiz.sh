# Times tables for children.  Five questions, and how many were right.
# random 9 gives a number from 1 to 9.  read waits for a line.

right=0
for question in 1 2 3 4 5; do
  a=$(random 9)
  b=$(random 9)
  echo -n "$question.  How much is $a x $b?  "
  read answer
  if [ "$answer" = $((a * b)) ]; then
    echo "Right!"
    right=$((right + 1))
  else
    echo "No, it is $((a * b))."
  fi
done

echo
if [ $right = 5 ]; then
  echo "All five.  Very good!"
else
  echo "$right of 5 were right."
fi
