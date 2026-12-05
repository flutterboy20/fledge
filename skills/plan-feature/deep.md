# plan-feature · Deep mode

Read only in Deep mode. It runs after the core questions of step 3 (API, scope, data, forks) and before the device and tests questions (steps 4 and 5).

Same rules as step 3: each question has your recommended answer, skip what the ticket, context, code or project rules already answer, skip what doesn't apply to this feature. "Go with your picks" takes every remaining recommendation, pick lists included.

## 1. Edge cases (one question each)
Go through the list; ask only the items that apply and aren't answered. Group two items into one question only when they share an answer.
- **States**: loading, empty, error, partial data (some fields missing)
- **Network**: offline, slow, timeout, retry; double tap / double submit
- **Data**: end of list, stale data when returning to the screen, edits from another device, very long or missing values
- **Session**: auth expires mid-flow, logout while a request runs
- **Lifecycle**: back navigation mid-flow, app backgrounded or killed, rotation or window resize, deep link straight into the screen
- **Device**: permission denied or "don't ask again", small phones, tablet or web if the app targets them
- **Input**: validation rules, max lengths, paste, keyboard covering fields
- **Access**: screen reader labels and actions, tap targets of 48dp or more, large text scaling, contrast; RTL and translations if the app is localized

## 2. Suggestions (pick lists)
One message per topic, not one question per item: up to 5 numbered ideas for **this** feature, your recommended picks, and the user replies with numbers or "none". Skip a topic when nothing is worth offering.
- No generic filler: each item names the screen, class or call it changes.
- Stay inside the project rules. An item that needs a new package says so.

Topics:
- **UX**: feedback (haptics, snackbars, undo), transitions, remembered choices, shortcuts
- **Performance**: smaller rebuilds (selectors, `const`), caching or prefetch, lazy lists and paging, image sizes and caching, debounce on search or input, heavy work off the UI isolate
- **Security / privacy**: tokens and personal data in secure storage, no personal data in logs or crash reports, input checks before sending, hiding sensitive screens in the app switcher
- **Observability**: logs at the key steps, crash breadcrumbs, analytics events (only if the app already has analytics)

## 3. Where answers go
- Edge-case answers → **Decisions**, and test scenarios if the user picks test types in step 5.
- Picked suggestions → their own tasks after the core tasks (step 6), each with **Done when**. The thin working path is still task 1.
- Suggestions not picked → the plan's **Later** section, one line each.
