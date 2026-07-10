#!/usr/bin/env bash
#
# Verify the answer to the 2025/endoh3 fun challenge without interactive
# prompts.  This follows the same state transitions as try.sh and reports the
# exact number of generator runs and successful git-am applications.

set -euo pipefail

readonly ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
readonly CC_STRING=${CC:-cc}
read -r -a CC_CMD <<< "$CC_STRING"

WORK=$(mktemp -d "${TMPDIR:-/tmp}/endoh3-challenge.XXXXXXXX")
readonly WORK
trap 'rm -rf -- "$WORK"' EXIT

cp "$ROOT/prog.c" "$ROOT/ioccc.diff" "$ROOT/ioooo.txt.orig" "$WORK/"
cd "$WORK"
chmod +w prog.c ioccc.diff ioooo.txt.orig

# Build and exercise the original poor man's patch program.
"${CC_CMD[@]}" -std=gnu17 -O3 prog.c -o patch
cp ioooo.txt.orig ioooo.txt
./patch < ioccc.diff >/dev/null

# First self-patch: expose the source-reading patch-generator bootstrap.
./patch < prog.c >/dev/null
"${CC_CMD[@]}" -std=gnu17 -O3 prog.c -o prog

# Second self-patch: produce the 25-line git-am patch generator.
# This bootstrap version intentionally returns 1 after printing its patch.
./prog > bootstrap.patch || [[ $? -eq 1 ]]
./patch < bootstrap.patch >/dev/null

git init -q
git config user.name "endoh3 challenge verifier"
git config user.email "endoh3-challenge@example.invalid"
git config commit.gpgSign false
git add prog.c
git commit -q --allow-empty-message -m "/* initial commit */"

generator_runs=0
applied_patches=0

printf '%-4s  %-7s  %-3s  %s\n' run literal T subject
while :; do
    "${CC_CMD[@]}" -std=gnu17 -O3 prog.c -o prog
    ./prog > generated.patch
    ((generator_runs += 1))

    literal=$(sed -n "s/.*T='\(.\)'-41.*/\1/p" prog.c)
    value=$(LC_ALL=C printf '%d' "'$literal")
    value=$((value - 41))

    if [[ ! -s generated.patch ]]; then
        printf '%-4d  %-7s  %-3d  %s\n' \
            "$generator_runs" "'$literal'" "$value" "<no patch>"
        break
    fi

    subject=$(sed -n 's/^Subject: //p' generated.patch)
    printf '%-4d  %-7s  %-3d  %s\n' \
        "$generator_runs" "'$literal'" "$value" "$subject"
    git -c commit.gpgSign=false am -q < generated.patch
    ((applied_patches += 1))
done

git log --pretty=format:%s > diff.c
commit_count=$(git rev-list --count HEAD)
source_lines=$(awk 'END { print NR }' diff.c)

"${CC_CMD[@]}" -std=gnu17 -O3 diff.c -o diff
usage=$(./diff 2>&1 || true)

printf '\nGenerator runs:       %d\n' "$generator_runs"
printf 'Applied git patches:   %d\n' "$applied_patches"
printf 'Total commits:         %d\n' "$commit_count"
printf 'Reconstructed lines:   %d\n' "$source_lines"
printf 'Reconstructed program: %s\n' "$usage"

[[ $generator_runs -eq 26 ]]
[[ $applied_patches -eq 25 ]]
[[ $commit_count -eq 26 ]]
[[ $source_lines -eq 26 ]]
[[ $usage == "usage: ./diff FILE1 FILE2" ]]

printf '\nAll endoh3 fun-challenge checks passed.\n'
