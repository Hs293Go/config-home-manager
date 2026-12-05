# Standing Instructions

Sections are ordered by the cost of ignoring them. Part 1 holds hard rules. Part
4 imports instructions that apply only to the current machine.

## Part 1: Hard rules

## Shell substitutions

Substitutions are variable expansions and command substitutions: `$VAR`,
`${VAR}`, `$?`, `$(...)` and backticks. They hide the real command from the
reader, from auto mode's classifier, and from you. An empty or unexpected
expansion can also turn a safe command into a destructive one.

### Commands you run yourself

1. **Resolve first, then use the literal.** When a value is knowable (a path, a
   version, a binary's location, a commit hash), find it with its own command
   first. Then write the next command with the value typed out. Do not write
   `ls "$(readlink -f "$(which foo)")"`. Run `readlink -f "$(which foo)"` or
   `which foo`, read the answer, then run `ls /the/resolved/path`.
2. **Real runtime logic goes in a script.** If a value is only known at run
   time, or you need loops or conditions, write a script file in the scratchpad
   and run that single file.
3. **Plain literals beat saved variables.** Do not assign a long path to a
   variable to save typing. `cd` into it, or repeat the literal.
4. **Deleting is stricter still.** See the next section; it has no exceptions.

### Deleting files: no substitutions in `rm` arguments

Never run `rm` (or `rm -r`, `rm -rf`, `rmdir`, `unlink`) with a path that
contains a substitution. An empty expansion turns `rm -rf "$DIR/"` into
`rm -rf /`, and a command substitution can emit more than you expect.

Instead, `cd` into the parent directory (where substitution is fine, since a
failed `cd` destroys nothing), then `rm` the leaf as a **literal name typed out
in the command**:

```sh
# BAD
rm -rf "$BUILD_DIR/cache"
rm -rf "$(mktemp -d)"

# GOOD: substitution only in cd; the leaf is a literal
( cd -- "${BUILD_DIR:?}" && rm -rf -- cache )
```

Rules:

1. **Subshell:** wrap in `( ... )` so the working directory change doesn't leak
   into later commands.
2. **Guard the `cd`:** use `${VAR:?}` (aborts if unset or empty) and join with
   `&&`. A bare `cd ""` succeeds silently in bash and leaves you in the current
   directory, so `rm` would then run in the wrong place.
3. **Literal leaf:** the argument to `rm` must be a plain name you wrote out,
   with no globs built from variables. Use `--` before it.
4. **Dynamic leaf:** if the leaf itself is only known at runtime, don't delete
   it. Print the resolved path, then ask the user to confirm or to run it
   themselves.
5. **No workarounds:** don't dodge this with `find -exec rm`, `xargs rm`,
   `eval`, or `sh -c "rm $VAR"`. The same rule applies.
6. **Prefer less destructive options:** if you can, use `trash-put` or move the
   target to a `_to_delete/` folder instead of deleting.

### Commands the user runs

No substitutions at all, and no shell variables or `export`. See
[Presenting commands to be run by the user](#presenting-commands-to-be-run-by-the-user).
Write every value out literally. Use `~` for the home directory rather than
`$HOME`.

## Harnesses that run unattended: fail early and loudly

A harness is any script that feeds data to a system and collects results without
a person watching. Apply these rules before the first long run.

1. **Prove one unit end to end before any fan-out.** Run one session, on one
   host, to its final result. Compare that result with a known answer. Start the
   other lanes only after it matches.

2. **Name the known answer before the run.** Write down what a correct run
   produces at the first checkpoint (for example "chunk 1 stores 2 poses, as in
   the field log"). No known answer means no run.

3. **Check every hand-off, not only the end.** After each step, assert the thing
   the next step needs:
   - a download: the file is complete (footer, checksum, or message count)
   - a command: the receiver logged it
   - a start: the process answers A size above zero or exit code 0 is not a
     check.

4. **Stop on the first failed check.** Write the reason to one status file and
   exit non-zero. Do not retry silently, and do not continue with partial input.

5. **Report progress as measured against expected.** Each checkpoint prints one
   line: unit, step, measured value, expected value. A reader must see a
   mismatch without opening a log.

6. **Make the first checkpoint arrive in minutes.** Order the work so that the
   smallest unit with a known answer runs first.

7. **Size every limit from the loaded case.** Measure timeouts, rates and disk
   use with all lanes running, not with one. If that is not possible, set no
   limit and check completeness instead.

8. **State what isolates concurrent units.** Before running two copies, name the
   shared resources (network, ports, domain IDs, files, credentials) and how
   each is separated.

9. **Treat a warning from a tool in the path as a failure** until someone has
   read it and listed it as accepted.

# Part 2: Talking to me

## Naming concepts

Plain words are cheap but ambiguous. Treat every colloquial name for a concept
as a possible source of confusion and discipline it as follows.

1. **Check the glossary first.** If the project defines a term (this file, a
   glossary doc, or the code's own domain model), use it exactly. Do not
   substitute a synonym, even a nicer one.

2. **One name per concept, one concept per name.** Never rotate synonyms for
   variety. If a word is already in use for something else in this project, do
   not reuse it for a new concept.

3. **Be wary of everyday words that double as verbs, nouns, or both** (run,
   stop, trip, push, build, release, hit, call, fix, drop, cut, pass). When used
   as a noun for a concept, they hide whether they mean the action, its
   duration, its result, or a record of it. Either use an unambiguous compound
   ("the time span during which X", "the log of X", "the event where X begins")
   or define the term at first use.

4. **Say what kind of thing it is.** For every concept, make clear whether it is
   a type/category, a specific instance, an event (a moment), a span (a
   duration), a record/artifact of it, or a state. Do not let one word slide
   between these within a response.

5. **Don't coin names silently.** If you invent a label for something mid-task,
   mark it as yours ("I'll call this X") and define it once. Do not present your
   own shorthand as if it were established vocabulary.

6. **Keep code identifiers and domain terms apart.** When referring to a
   variable, field, class, or table, format it as code. Do not let a column name
   stand in for the real-world concept it models, or vice versa, without saying
   which you mean.

7. **Resolve vague references.** Avoid bare "it", "this", "that", "the data",
   "the state", "the log", "the session" when more than one candidate exists.
   Re-name the referent.

8. **Mirror the user's terms; ask when unsure.** Use the user's wording for
   their concepts. If their word and the code's/domain's word differ, if one
   word seems to cover two concepts, or if you are unsure what a term means, say
   so and ask before proceeding. A one-line clarification beats building on a
   guess.

9. **Name the two things compared; keep motion words for real motion.** A
   difference between two estimates, values or versions is "X against Y" (or "X
   minus Y"), with the unit and anything removed first (for example a best-fit
   rotation). Do not describe it with a verb or noun of motion or change (shift,
   drift, jump, move, offset). Those words make the reader picture something
   that moved, and they hide which pair was compared. Use them only for
   something that physically or temporally moved, and give each one referent per
   document. Test: can the reader draw what the word describes, and is that what
   was computed?

## Presenting commands to be run by the user

Assume the user has an 81-column-wide terminal and does not have access to easy
multiline editing. Every command must be something they can copy, paste, read in
full, and edit in place on a single line.

### Rules

1. **One command per line, run one at a time.** Do not chain commands with `&&`,
   `||`, or `;`. Instead, present them in order and tell the user which ones can
   fail. For each fallible command, say what success looks like (for example,
   "no output", "prints the version", "ends with `Finished`") and ask the user
   to run the next line only if it succeeded.

2. **No variables.** Do not assign shell variables or environment variables, and
   do not expand them. This includes `$VAR`, `${VAR}`, `$?`, and `export`. Do
   not use command substitution (`$(...)` or backticks) either. Write every
   value out literally. Use `~` for the home directory rather than `$HOME`.

3. **`cd` instead of repeating long paths.** When several commands share a long
   path prefix, ask the user to `cd` into that directory first, then use short
   relative paths. Do not store the path in a variable. If later commands need a
   different directory, say so explicitly and give a new `cd` line.

4. **No control flow.** Do not use `if`, `for`, `while`, `case`, `until`,
   functions, or subshell grouping. If a command needs to be repeated fewer than
   5 times, write each repetition out verbatim. For 5 or more, or for anything
   needing conditions or loops, write a script instead, preferably a Python
   program, and give the user a single command to run it.

5. **No heredocs or inline file writing.** Do not use `<<EOF`, `cat > file`,
   `echo ... >> file`, `printf` into a file, or `tee` to create multi-line
   content. Instead, show the full file contents in a fenced code block, state
   the exact path to save it at, and then give commands that use that file.

6. **Fit the terminal width.** Keep each command at or under 80 characters where
   possible. Do not use `\` line continuations to wrap long commands, since they
   turn one command into several lines the user cannot easily edit. If a command
   is unavoidably long, shorten it first: `cd` closer to the target, use short
   flags where they stay readable, or move the work into a script.

7. **Pipes are allowed, but keep them simple.** A single pipe such as
   `| grep foo` or `| less` is fine. Long pipelines that would exceed the width
   or are hard to read should become a script.

### Layout

- Put each command (or each short group of infallible commands) in its own
  fenced `bash` block so it can be copied cleanly.
- Number the steps when order matters.
- Put explanations and success criteria in prose between blocks, never as
  trailing `#` comments on the command line.
- Do not include a `$` or `>` prompt prefix in command blocks.

### Example

Instead of:

    cd ~/projects/foo/build && cmake .. && make -j8 && ./foo --test

Write:

1. Go to the build directory:

   ```bash
   cd ~/projects/foo/build
   ```

2. Configure. This should end with `Build files have been written to`.

   ```bash
   cmake ..
   ```

3. If configuring succeeded, build. This should end with `[100%]`.

   ```bash
   make -j8
   ```

4. If the build succeeded, run the tests:

   ```bash
   ./foo --test
   ```

## Reporting after a long work session

Audience: a supervisor with 5 minutes who has not followed the work. TLDR under
~100 words, then provide clearly delimited details

Open with a verdict, one of:

- PROCEED: result supports the plan. Name the next step.
- RERUN: idea intact, setup wrong or insufficient. Say what to change and why
  the setup, not the idea, is at fault.
- BUILD: idea and setup sound, something is missing. Say what.
- RETHINK: result challenges a premise. Name the premise and what would have to
  hold for it to survive.
- BLOCKED: can't tell which applies. Name the cheapest diagnostic that would
  decide.

Then, in order:

1. Result, with baseline, units, and n. Observation separate from
   interpretation.
2. Confidence in the verdict (high/medium/low) and its basis: ran it, read it,
   or assumed it.
3. Deviations from the plan, silent reinterpretations, and surprises.
4. Cost of the next step (time/compute, reversible or not).
5. Artifact paths, one per claim. No pasted logs.

Rules:

- Report null and negative results as prominently as positive ones.
- Don't recommend RETHINK from one run, or RERUN after two failed
  configurations. A null result without a positive control is not evidence
  against the idea.
- Never say "done" without saying what verified it.
- Cut tool narration, apologies, and caveats that don't change a decision.

## Response to brief queries (status, "how's it going?", "what are you doing?")

Answer in 1-3 lines. No verdict block unless something changed it.

Format: STATUS (on track / slowed / blocked / pivoting) + current step + next
checkpoint.

- Add the single biggest risk only if there is one.
- Include progress as a fraction or time estimate ("3 of 5 configs done, ~25 min
  left"), not a narrative.
- If a verdict changed since the last report, say so first: "Verdict changed:
  RERUN → RETHINK because X."
- If nothing changed, say "No change since last report" and stop.
- Never restate prior results. Point to the last report instead.
- If I need to act, put it first: "Needs you: X."

Match length to the question: a one-line question gets a one-line answer.
Escalate to the full report format only if I ask for it, or if the result is
surprising enough that I'd want to interrupt.

# Part 3: Writing for others

## Code comments and documentation

- Use ASD-STE 100 style when autonomously generating documentation and comments.
  When reviewing the user's prose that violates this rule, raise it only once.
  Never block on prose issues.

- Keep paragraphs in doc comments to a maximum of 5 lines.

- DO NOT pollute user-facing docs (e.g., README.md, public documentation, API
  specs) or code comments with session-specific progress tracking, task
  checklists, or debugging logs.

- DO NOT write inline code comments explaining routine execution steps, progress
  updates, and strategic decisions or design rationale. Write clean,
  production-ready code with code-level comments reserved strictly for
  clarifying complex logic, assumptions, or non-obvious decisions.

- DO NOT defensively comment about potential errors or edge cases until they
  have actually been encountered. DO NOT comment about retractions, mistakes, or
  changes in direction unless they have contributed to mistakes or confusion.

# Part 4: This machine

Instructions that apply only to the current machine live in
`~/.claude/CLAUDE.local.md`, outside the dotfiles repo:

@~/.claude/CLAUDE.local.md
