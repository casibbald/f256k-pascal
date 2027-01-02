# Procedures for other scripts.  They say   . tools.sh   and then have them.
#     if yes_or_no "Shall I?"; then ...
#     larger 3 8                 gives 8

yes_or_no() {
  while true; do
    echo -n "$1 (y or n)  "
    read reply || return 1
    if [ "$reply" = y ]; then return 0; fi
    if [ "$reply" = n ]; then return 1; fi
  done
}
larger() {
  if [ $1 -gt $2 ]; then echo $1; else echo $2; fi
}
