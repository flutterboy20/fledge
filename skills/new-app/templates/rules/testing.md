---
paths:
  - "test/**"
  - "lib/**/*.dart"
---

# Testing

**The user chooses the tests.** Write only the test types and scenarios listed in the feature's test plan (`docs/features/<f>/<f>_plan.md`) and the task's `Tests:` line, or what was confirmed for a ticket. Never add other types on your own; suggest them instead.

Chosen tests are written first: write the failing test, run it, see it fail for the right reason, then implement.

| Type | Tool | What to test |
|---|---|---|
| Unit: repository | `network.md` › Tests (fledge default: `mocktail` mock of `Dio`) | success maps to model, each failure maps to the right `AppFailure` |
| Unit: state | `state.md` › Tests (fledge default: `bloc_test` + mocked repository) | the exact sequence of states for each public method |
| Widget | `testWidgets` with the state holder faked as `state.md` › Tests says | each state renders the right thing; taps call the right method |
| Golden | `alchemist`, tag `golden` | the chosen screens; light + dark. plan-feature pre-selects it for screens with `Reach: tests only`, whose golden image is their only picture |
| Integration | `integration_test` in `integration_test/` | the chosen end-to-end flows on a device |

- Mirror `lib/` paths under `test/` (`lib/features/auth/cubit/login_cubit.dart` → `test/features/auth/cubit/login_cubit_test.dart`). An app without tests yet: start that mirror with the first test.
- One behavior per test. Name tests as sentences: `emits [loading, success] when login succeeds`.
- Test behavior, not implementation: no asserting on private fields or call counts that don't matter.
- Shared test helpers go in `test/helpers/` (`pumpApp` wraps l10n + theme).
- Never weaken or delete a failing test to get green. Fix the code, or ask. No `skip:`, `@Skip`, `anything` matchers, loosened expectations, or `// ignore:` without a reason comment above it (the post-edit hook blocks these).
