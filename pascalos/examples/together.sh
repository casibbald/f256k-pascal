# Two things at once.  & lets a program work by itself, $! is its number, and wait waits for it

(sleep 2; echo "The slow one is ready.") &
slow=$!
echo "I need not wait for it."
echo "Now I do."
wait $slow
echo "Both are done."

sleep 1000 &                    # and one that takes too long
kill $!
wait $!
echo "That one was ended, with $?."      # 128 and the number of the signal: 15
