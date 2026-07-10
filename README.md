# Solution to the 2025/endoh3 fun challenge

Solution by **Jack Mahoney** ([@jackmhny](https://github.com/jackmhny)), 2026.

[![./verify.sh asciinema](https://asciinema.org/a/V5Fn8bvKz1okQFMW.svg)](https://asciinema.org/a/V5Fn8bvKz1okQFMW)

This repository contains a solution to the
[2025/endoh3 fun challenge](https://www.ioccc.org/2025/challenge.html#endoh3):

> Explain why the `git-am` patch generator must be used about 25 times to
> produce a unified diff tool.

## Short answer

There are exactly **25 successful `git am` applications**, because the final
diff program has 26 physical lines but its last line is already supplied by
the initial commit.  Each generated patch contributes exactly one of the other
25 lines as its commit subject.

The generator is actually run 26 times.  Its countdown takes the values 26
through 2 on the 25 runs that emit patches.  The final run has countdown value
1 and deliberately emits nothing, allowing `try.sh` to detect the end of the
chain.

## Where 25 comes from

After the original patch program has patched itself twice, the resulting
25-line source is the Git email-patch generator used by `try.sh`.  Its
countdown is initialized by:

```c
T='C'-41
```

Since the character code for `C` is 67, the initial value is 26.  On a run
whose value is `T`, the subject passed to the generated email is selected by:

```c
B[T - 1]
```

The actual obfuscated expression is `T[B-1]`.  C's symmetric subscript rule
makes this equivalent to `B[T-1]`.  Thus the first generated commit gets line
25 of the hidden program, the next gets line 24, and so on.  The generator
also emits a one-line patch that decrements the character in its own countdown
expression.  The first and last such changes are:

```diff
-T='C'-41
+T='B'-41

-T='+'-41
+T='*'-41
```

This decrement is constructed from the template character `')'`, whose code
is 41.  Adding `T` produces the current countdown character, while the
obfuscated integer operation `~-x` produces `x-1` for the replacement
character.

Patch emission is guarded by `1<T`.  Consequently, the productive countdown
values are the inclusive range 26 down to 2:

```text
26 - 2 + 1 = 25
```

At `T == 1`, the source contains `T='*'-41`; the generator emits no email or
patch.  That empty output satisfies the loop's termination test in `try.sh`:

```sh
./prog > _patch.tmp
[[ -s _patch.tmp ]] || break
```

So the shell loop has 26 generator invocations but only 25 invocations of
`git am`:

| Generator run | Literal | `T` | Result |
|---:|:---:|---:|:---|
| 1 | `C` | 26 | Subject gets hidden line 25; patch changes `C` to `B` |
| 2 | `B` | 25 | Subject gets hidden line 24; patch changes `B` to `A` |
| ... | ... | ... | One line per commit |
| 25 | `+` | 2 | Subject gets hidden line 1; patch changes `+` to `*` |
| 26 | `*` | 1 | No output; loop terminates |

## Why the subjects become a program

Before the loop, `try.sh` creates one ordinary commit with the subject:

```c
/* initial commit */
```

That subject is line 26 of the hidden C program.  The 25 generated commits are
then added in reverse source order: line 25 first and line 1 last.  Because
`git log` prints the newest commit first, this command reverses them into
normal source order:

```sh
git log --pretty=format:%s > diff.c
```

The resulting `diff.c` therefore consists of:

```text
newest generated subject:  hidden line 1
...
oldest generated subject:  hidden line 25
initial commit subject:     hidden line 26
```

The generated source uses `T=')'-41`, which is zero.  That selects the other
half of the polyglot-like program: the unified-diff implementation instead of
the patch-generator path.

The count is therefore structural, not merely an observed runtime accident:
**26 final source lines minus one line supplied by the initial commit equals
25 generated Git patches.**

## Reproduce the result

Run the original interactive demonstration with:

```sh
./try.sh
```

Or run the non-interactive counter supplied with this solution:

```sh
./verify.sh
```

It checks that there are 26 generator runs, 25 applied email patches, 26 total
commits, and 26 lines in the reconstructed and compilable `diff.c`.

## Original entry documentation

The winning entry's unmodified README is preserved in
[README_ORIGINAL.md](README_ORIGINAL.md).
