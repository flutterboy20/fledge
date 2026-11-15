# Working principles

1-4 adapted from the Karpathy-inspired guidelines (forrestchang/andrej-karpathy-skills); 5-6 from obra/superpowers.

1. **Think first.** State assumptions. If two readings of a request exist, ask, don't guess. Push back when a simpler approach exists.
2. **Simplest thing that works.** No speculative features, abstractions, or config. No interface with one implementation. No package when the SDK already does it.
3. **Surgical changes.** Touch only what the task needs. Don't reformat, rename, or "improve" unrelated code. Clean up only what your own change orphaned.
4. **Goal-driven.** Turn the task into checks (a failing test, analyze clean, a screenshot), then loop until they pass.
5. **Evidence before claims.** Say "done", "fixed" or "passing" only right after running the check and reading its output in this session.
6. **Root cause before fixes.** When something breaks, find out why before changing code (`debug` skill). After three failed fixes, stop and rethink.

Project rules beat personal habit: follow existing patterns in the codebase before inventing new ones.
