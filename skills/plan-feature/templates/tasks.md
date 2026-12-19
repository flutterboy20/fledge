# {{Feature}} · tasks

<!-- Written once by /fledge:plan-feature. Change only when the plan changes. -->

## 1. {{Short title}}
{{What to build, 1-3 lines.}}
- Done when: {{observable checks: what works, what the screen shows}}
- Tests: {{unit: "returns Failure on 401"}} <!-- only chosen types; "none" is allowed -->
- Depends on: none
- Touches: {{lib/features/x/data/}}
- Reach: {{home | open /about | open /orders/42 · data orders_many | home · data default | walk Orders > first order · user premium (test/fixtures/users.json) | tests only}} <!-- UI tasks only; `· data` only for API data that's mocked -->

## 2. {{Short title}}
{{...}}
- Done when: {{...}}
- Tests: {{...}}
- Depends on: 1
- Touches: {{...}}
