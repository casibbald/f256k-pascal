# A menu.  q ends it.

line() { echo "------------------------------"; }

while true; do
  line
  echo "1   What is here?"
  echo "2   What time is it?"
  echo "3   Which programs run?"
  echo "q   The end"
  line
  echo -n "Which one?  "
  read key || exit
  if [ "$key" = 1 ]; then ls
  elif [ "$key" = 2 ]; then date
  elif [ "$key" = 3 ]; then ps
  elif [ "$key" = q ]; then break
  else echo "There is no $key."
  fi
done
echo "Bye!"
