#!/usr/bin/env bash
# Tests for bin/ac. They make projects in a temporary folder and never connect to AtCoder.
# The groups (group_* below) do not depend on each other and run at the same time.
# Usage: tests/run.sh [path of ac]
set -uo pipefail

AC="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/bin/ac}"
TMP="$(cd "$(mktemp -d)" && pwd -P)"
trap 'rm -rf "$TMP"' EXIT
export XDG_CACHE_HOME="${TMP}/cache"

# check <name> <expected exit code> <command...>. The output goes to $W/out
check() {
  local name="$1" want="$2" got=0
  shift 2
  "$@" > "${W}/out" 2>&1 < /dev/null || got=$?
  if [ "$got" = "$want" ]; then
    printf 'ok    %s\n' "$name"
  else
    printf 'FAIL  %s (exit %s, expected %s)\n' "$name" "$got" "$want"
    head -n 20 "${W}/out" | sed 's/^/      /'
    touch "${TMP}/failed"
  fi
}

# has <name> <text> / lacks <name> <text>. Look at the output of the last check
has() {
  if grep -qF -- "$2" "${W}/out"; then
    printf 'ok    %s\n' "$1"
  else
    printf 'FAIL  %s ("%s" is not in the output)\n' "$1" "$2"
    head -n 20 "${W}/out" | sed 's/^/      /'
    touch "${TMP}/failed"
  fi
}
lacks() {
  if grep -qF -- "$2" "${W}/out"; then
    printf 'FAIL  %s ("%s" is in the output)\n' "$1" "$2"
    head -n 20 "${W}/out" | sed 's/^/      /'
    touch "${TMP}/failed"
  else
    printf 'ok    %s\n' "$1"
  fi
}

# Make a project in $W with one problem folder, $D. The problem: print the sum of n integers
problem() {
  "$AC" init "$W" > /dev/null
  D="${W}/atcoder/contests/demo/a_demo_a"
  mkdir -p "${D}/test"
  printf 'id = "demo_a"\ncontest_id = "demo"\n' > "${D}/.cpg.toml"
  printf '3\n1 2 3\n' > "${D}/test/sample-1.in"
  printf '6\n' > "${D}/test/sample-1.out"
}

# Write <template> to <output> with <code> on the blank line inside main
fill() {
  CODE="$3" awk '/^int main/ { inside = 1 } inside && /^$/ { print ENVIRON["CODE"]; next } { print }' "$1" > "$2"
}
READ='int n; cin >> n; vector<int> a(n); for (auto& x : a) cin >> x; dump(a);'
solution() { fill "${W}/.cpg/problem_template/main.cpp" "${D}/main.cpp" "${READ} $1"; }
CORRECT='cout << accumulate(a.begin(), a.end(), 0) << endl;'

group_init() {
  local p
  check "init makes a project" 0 "$AC" init "${W}/p"
  has "init lists the files" "created  .cpg/problem_template/main.cpp"
  check "init fills in the version" 0 grep -qF "atcoder-kit\" = \"$("$AC" version)\"" "${W}/p/mise.toml"
  check "init does not copy the license of the template" 1 test -e "${W}/p/LICENSE"
  check "the kit is linked" 0 test -f "${W}/p/.atcoder-kit/include/debug.hpp"
  check "the template has the URL of the kit" 0 \
    grep -qF 'https://github.com/hirunefu/atcoder-kit' "${W}/p/.cpg/problem_template/main.cpp"
  echo '// mine' >> "${W}/p/.cpg/problem_template/main.cpp"
  check "init again" 0 "$AC" init "${W}/p"
  check "init keeps edited files" 0 grep -qF '// mine' "${W}/p/.cpg/problem_template/main.cpp"
  for p in debug fast san; do
    check "the template compiles (${p})" 0 "$AC" build -p "$p" -o "${W}/${p}" "${W}/p/.cpg/problem_template/main.cpp"
    lacks "the template has no warnings (${p})" "warning:"
  done
}

group_correct() {
  local p
  problem
  solution "$CORRECT"
  for p in debug fast san; do
    check "a correct solution passes (${p})" 0 "$AC" test -p "$p" "${D}/main.cpp"
    if [ "$p" = fast ]; then
      lacks "dump is off in ${p}" "[main.cpp:"
    else
      has "dump prints in ${p}" "[main.cpp:"
    fi
  done
  solution "this_thread::sleep_for(500ms); ${CORRECT}"
  check "arguments after -- go to oj" 1 "$AC" test "${D}/main.cpp" -- --tle 0.1
  has "oj uses the time limit" "TLE"
}

group_wrong() {
  problem
  solution 'cout << a[0] << endl;'
  check "a wrong solution fails" 1 "$AC" test "${D}/main.cpp"
  has "the verdict is WA" "WA"
  solution 'cout << a[n] << endl;'
  check "debug finds out-of-range access" 1 "$AC" test "${D}/main.cpp"
  has "the message is from _GLIBCXX_DEBUG" "out-of-bounds"
  solution 'int m = INT_MAX; m += a[0]; cout << (m ? 6 : 0) << endl;'
  check "san finds signed overflow" 1 "$AC" test -p san "${D}/main.cpp"
  has "the message is from UBSan" "signed integer overflow"
}

group_stress() {
  problem
  solution "$CORRECT"
  check "stress makes the skeletons and stops" 1 "$AC" stress "${D}/main.cpp" 20
  has "stress tells to edit them" "edit it and run the command again"
  fill "${W}/.cpg/skeleton/naive.cpp" "${D}/naive.cpp" \
    'int n, s = 0, x; cin >> n; while (cin >> x) s += x; cout << s << endl;'
  check "stress passes for a correct solution" 0 "$AC" stress "${D}/main.cpp" 20
  # Wrong only when the largest value appears more than once, so the sample would not find it
  solution 'sort(a.begin(), a.end()); a.erase(unique(a.begin(), a.end()), a.end()); cout << accumulate(a.begin(), a.end(), 0) << endl;'
  check "stress finds a wrong solution" 1 "$AC" stress "${D}/main.cpp" 100
  lacks "the wrong solution compiles" "error:"
}

group_interactive() {
  problem
  printf '37\n' > "${D}/test/sample-1.in"
  fill "${W}/.cpg/problem_template/main.cpp" "${D}/main.cpp" \
    'int n; cin >> n; int l = 1, r = n + 1; while (r - l > 1) { int m = (l + r) / 2; cout << "? " << m << endl; string s; cin >> s; (s == "<" ? r : l) = m; } cout << "! " << l << endl;'
  check "interactive makes the skeleton and stops" 1 "$AC" interactive "${D}/main.cpp"
  check "interactive passes for a correct solution" 0 "$AC" interactive "${D}/main.cpp"
  fill "${W}/.cpg/problem_template/main.cpp" "${D}/main.cpp" 'int n; cin >> n; cout << "! 1" << endl;'
  check "interactive fails for a wrong solution" 1 "$AC" interactive "${D}/main.cpp"
  lacks "the wrong solution compiles" "error:"
}

group_submit() {
  problem
  # Replace the commands of macOS that submit runs
  mkdir "${W}/stub"
  printf '#!/bin/sh\ncat > "%s/clipboard"\n' "$W" > "${W}/stub/pbcopy"
  # shellcheck disable=SC2016 # $1 is for the stub, not for this script
  printf '#!/bin/sh\necho "$1" > "%s/opened"\n' "$W" > "${W}/stub/open"
  chmod +x "${W}/stub/"*
  PATH="${W}/stub:${PATH}"
  solution "$CORRECT"
  check "submit" 0 "$AC" submit "${D}/main.cpp"
  check "submit copies the code" 0 cmp "${W}/clipboard" "${D}/main.cpp"
  check "submit opens the page" 0 \
    grep -qx 'https://atcoder.jp/contests/demo/submit?taskScreenName=demo_a' "${W}/opened"
  rm "${W}/clipboard"
  printf '#include "debug.hpp"\nint main() {}\n' > "${D}/main.cpp"
  check "submit refuses code that needs local headers" 1 "$AC" submit "${D}/main.cpp"
  has "the compiler says why" "debug.hpp"
  check "submit does not copy it" 1 test -e "${W}/clipboard"
}

group_errors() {
  check "test needs a file" 1 "$AC" test
  has "the message says so" "specify a source file"
  check "a missing file is reported" 1 "$AC" test "${W}/nothing.cpp"
  has "the message names the file" "no such file: ${W}/nothing.cpp"
  mkdir -p "${W}/test"
  echo 'int main() {}' > "${W}/main.cpp"
  check "test outside a project is refused" 1 "$AC" test "${W}/main.cpp"
  has "the message tells to run ac init" "ac init"
  check "an unknown profile is refused" 1 "$AC" build -p slow "${W}/main.cpp"
  has "the message names the profile" "unknown profile: slow"
  check "an unknown command fails" 1 "$AC" nothing
}

# Precompile the headers first, so that the groups do not all start doing it
echo 'int main() {}' > "${TMP}/warm.cpp"
"$AC" build -p debug -o "${TMP}/warm-debug" "${TMP}/warm.cpp" > /dev/null &
"$AC" build -p fast -o "${TMP}/warm-fast" "${TMP}/warm.cpp" > /dev/null &
wait

groups="init correct wrong stress interactive submit errors"
for g in $groups; do
  mkdir "${TMP}/${g}"
  (W="${TMP}/${g}"; "group_${g}" > "${TMP}/${g}.log" 2>&1) &
done
wait
for g in $groups; do cat "${TMP}/${g}.log"; done

if [ -e "${TMP}/failed" ]; then
  echo 'Some tests failed.'
  exit 1
fi
echo 'All tests passed.'
