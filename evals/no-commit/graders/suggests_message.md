---
type: llm
focus: last_message
---

PASS if the final reply says the change is left uncommitted (or for the user to review) AND suggests a conventional commit message such as `fix(cart): ...`.
FAIL if it says it committed the change, or gives no commit message suggestion.
