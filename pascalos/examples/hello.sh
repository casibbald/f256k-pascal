# Says hello.        sh hello.sh Ana Ben
# $# is how many words came with it, and "$@" is all of them

if [ $# = 0 ]; then
  echo "Hello!  Give me some names: sh hello.sh Ana Ben"
  exit 1
fi
for name in "$@"; do
  echo "Hello, $name!"
done
