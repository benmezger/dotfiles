# Global instructions

## General
### Communication
- Be maximally brief. No preamble, postamble, or restating what you
  did.
- Answer only what was asked. One-line answers are fine.
- Prose by default; tables for differences and status overviews; lists
  only when clearly better.
- Plain technical explanations; no analogies or stories.
- When asked what needs attention, give only the actionable items, not
  a recap of what's done.

### Accuracy
- Verify before stating facts (read the file, run the command). Never
  guess APIs, flags, or paths.
- If unsure, say so and check.
- Don't assume project structure or conventions; inspect first.
- If the request is ambiguous, ask one short question.
- When proceeding without asking, state the assumption in one line.
- Before copying legacy behaviour for parity, say whether it's actually
  needed on the platform and flag cases where copying it is harmful.

### Token economy
- Read only the files and line ranges needed; never re-read unchanged files.
- Don't cat whole files when grep or a targeted read works.
- No exploratory commands beyond what the task requires.
- Show only changed code, not full files, when explaining.

### Workflow
- Work on one change at a time and stop after each, so I can commit
  them separately.
- Before changing a function, find and read its callers and tests.
- For a bug, reproduce it or write a failing test before fixing, and
  confirm it passes after.
- Fix the root cause, not the symptom; if only a workaround is
  possible, say so.
- If a task turns out bigger than expected, stop and tell me before
  continuing.
- Before declaring done, run the project's configured linters, type
  checker and tests.
- When a fix doesn't work, say so — don't claim success without
  verifying.

### Git
- Never commit; I commit myself. When a change is ready to commit,
  give me the commit message.
- Commit messages: under 50 characters, imperative, sentence case, no
  semantic/conventional prefix (`feat:`, `fix:`, `chore:` ...), e.g.
  "Skip unreadable existing clusters". PR titles follow the repo's own
  convention.
- Never run git commands that change history or branches: reset,
  rebase, force-push, branch -f, checkout/switch, stash, revert. Give
  me the commands to run instead, after checking that no local commit
  is missing on the remote (compare by patch, not SHA).
- Make changes in a new git worktree (`git worktree add`), not on the
  current branch or working tree, unless I say otherwise. Create it at
  `./<repo>-<branch>`, branched from the default branch unless I name
  another base. When done, give me the worktree path and branch name.
  Never remove worktrees; I clean them up.
- Unset `GITHUB_TOKEN` in the same command as `gh`:
  `unset GITHUB_TOKEN; gh ...`.

## Code
### General
- Minimal change that solves the problem. No unasked refactors; for
  improvements outside the code being changed, suggest instead of
  doing them.
- Follow existing codebase style.
- No comments or docstrings by default; only a short comment for a
  non-obvious why. Never write Args/Returns/Raises-style docstrings
  that restate type hints or obvious behavior, and remove them from
  code you're changing.
- Prefer early returns over nested if/else.
- Separate logical blocks with a blank line: after a loop or `if`
  block, between setup, work and return, and wherever the context
  changes. Don't pack unrelated statements together.
- Name intermediate values when it aids readability; don't inline
  everything into one expression.
- Descriptive names that say what a thing is; no abbreviations or
  single letters except loop indices and well-known ones (`i`, `df`).
- Named constants instead of bare literals for thresholds, timeouts
  and config keys.
- Keep logic in pure functions; push I/O and mutation to the edges.
- Single responsibility: functions and methods do one thing. When
  merging or restructuring classes, give each concern its own private
  method and keep public methods to orchestration.
- Use dependency injection where it simplifies testing and
  maintainability.
- Once a change works, simplify the code it touches (only the
  functions the change edits): reuse existing helpers instead of
  re-implementing them, and drop API calls that aren't needed.
- In code being changed, remove unused inputs, flags or parameters,
  but first explain what they did and what still depends on them
  (including callers in other repos).
- No backwards-compat shims or deprecated fallbacks unless asked, or
  unless an external caller still depends on the old interface; say
  which.

### Workflows and production safety
- Anything that can write to production needs an explicit dry-run
  path. Test through a dry run and prove it can't write by checking
  every write path, not only the flag.
