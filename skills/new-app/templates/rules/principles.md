# Working principles

1-4 adapted from the Karpathy-inspired guidelines (forrestchang/andrej-karpathy-skills); the ladder in 2 from dietrichgebert/ponytail; 5-6 from obra/superpowers.

1. **Think first.** State assumptions. If two readings of a request exist, ask, don't guess. Push back when a simpler approach exists.
2. **Simplest thing that works.** No speculative features, abstractions, or config. No interface with one implementation. Once you understand the change, stop at the first rung that holds: does it need to exist at all? → already in this codebase (`lib/core/`, the feature's own code) → Dart/Flutter SDK → a package already in `pubspec.yaml` → one line → only then the minimum new code. A deliberate shortcut with a known limit gets a `// simplified: <limit>, <upgrade path>` comment.
3. **Surgical changes.** Touch only what the task needs. Don't reformat, rename, or "improve" unrelated code. Clean up only what your own change orphaned.
4. **Goal-driven.** Turn the task into checks (a failing test, analyze clean, a screenshot), then loop until they pass.
5. **Evidence before claims.** Say "done", "fixed" or "passing" only right after running the check and reading its output in this session.
6. **Root cause before fixes.** When something breaks, find out why before changing code (`debug` skill). After three failed fixes, stop and rethink.
7. **Never commit on your own.** Leave changes uncommitted (and new files untracked) so the developer reviews the diff in the IDE; run `git add`/`git commit` only when asked. End every reply that changed code with the changed files and a suggested conventional commit message, for example: "Left uncommitted for your review. Suggested: `fix(cart): include the first item in the total`".
8. **Never throw away uncommitted work.** The developer's review depends on it. No `git reset --hard`, `git checkout -- <file>`, `git restore`, `git clean` or deleting files you didn't create, unless the user asks. To undo your own change, edit it back. To set work aside, ask before `git stash`.

Project rules beat personal habit: follow existing patterns in the codebase before inventing new ones.
