#!/usr/bin/env bash
# Compares the (C) and (K) marks of a recipes.md with the C and K columns of a tools.md.
#
#   tools/recipe-marks.sh <tools.md> <recipes.md>
#
# A call is a list line, indented or not, such as "- Call: `tool action` or `action` (C, K)". Only a list line of that
# form is read: a call in a numbered step, or after a label with a backtick or a colon, is not. An alternate after "or"
# may name its own tool: "`tool action` or `tool action`". A mark, (C), (C*), (K), (C, K) or (C*, K), stands right after
# an action. It counts for that action and for the alternates before it that have no mark of their own. Anywhere else on
# the line it is a problem.
# C* in the C column accepts any mark, and none. Neither file is compared with a server.
#
# Prints one line per problem: <recipes.md>:<line>: <tool> <action> <problem>.
# Exit 0 with no problem, 1 with problems, 2 when a file is missing or the arguments are wrong.
# Bash 3.2 compatible.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  printf 'usage: tools/recipe-marks.sh <tools.md> <recipes.md>\n' >&2
  exit 2
fi
for file in "$1" "$2"; do
  if [ ! -f "$file" ]; then
    printf '%s is missing\n' "$file" >&2
    exit 2
  fi
done

# awk's exit status is the status of this script.
awk '
  function report(action, problem) {
    printf "%s:%d: %s %s\n", FILENAME, FNR, action, problem
    problems++
  }
  function compare(action, letter, found, wanted) {
    if (found == wanted || wanted == "C*") return
    if (found == "") report(action, "has no (" letter "), but its " letter " column in tools.md says " wanted)
    else if (wanted == "") report(action, "is marked (" found "), but its " letter " column in tools.md is empty")
    else report(action, "is marked (" found "), but its " letter " column in tools.md says " wanted)
  }
  FNR == NR {
    if (/^### /) { tool = $2; next }
    if (/^##? /) { tool = ""; next }
    if (tool != "" && /^\| `[a-z0-9_]+` \|/) {
      split($0, cell, "|")
      gsub(/[ `]/, "", cell[2])
      gsub(/ /, "", cell[6])
      gsub(/ /, "", cell[7])
      asks[tool " " cell[2]] = cell[6]
      credential[tool " " cell[2]] = cell[7]
    }
    next
  }
  /^[ \t]*- [^:`]*: `[a-z0-9_]+ [a-z0-9_]+`/ {
    calls++
    rest = $0
    sub(/^[ \t]*- [^:`]*: /, "", rest)
    before = substr($0, 1, length($0) - length(rest))
    count = 0
    marked = 0
    while (match(rest, /^`[a-z0-9_]+( [a-z0-9_]+)?`/)) {
      action = substr(rest, 2, RLENGTH - 2)
      rest = substr(rest, RLENGTH + 1)
      if (index(action, " ") > 0) tool = substr(action, 1, index(action, " ") - 1)
      else action = tool " " action
      call[++count] = action
      if (match(rest, /^ \((C\*?(, K)?|K)\)/)) {
        found = substr(rest, 3, RLENGTH - 3)
        rest = substr(rest, RLENGTH + 1)
        while (marked < count) mark[++marked] = found
      }
      if (rest !~ /^ or `/) break
      rest = substr(rest, 5)
    }
    while (marked < count) mark[++marked] = ""
    for (i = 1; i <= count; i++) {
      if (!(call[i] in asks)) {
        report(call[i], "is not in tools.md")
        continue
      }
      key = (mark[i] ~ /K$/) ? "K" : ""
      sub(/(, )?K$/, "", mark[i])
      compare(call[i], "C", mark[i], asks[call[i]])
      compare(call[i], "K", key, credential[call[i]])
    }
    # A letter after "(C" or "(K" makes it a word, not a mark.
    if ((before rest " ") ~ /\([CK][^A-Za-z]/) report(call[1], "has a mark that does not follow its action")
  }
  END {
    if (calls == 0) {
      printf "%s: no call found\n", FILENAME
      problems++
    }
    exit (problems > 0)
  }
' "$1" "$2"
