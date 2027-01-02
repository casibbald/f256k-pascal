# All that is in a folder, and in the folders in it.         sh tree.sh /Documents
# A procedure that calls itself.  The ( ) make a new shell each time, so that $name and $room belong to this round only

tree() {
  for name in "$1"/*; do
    if [ -d "$name" ]; then
      echo "$room$name/"
      (room="$room  "; tree "$name")
    elif [ -f "$name" ]; then
      echo "$room$name"
    fi
  done
}

where=$1
if [ -z "$where" ]; then where=.; fi
room=
tree "$where"
