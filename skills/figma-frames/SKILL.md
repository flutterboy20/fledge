---
name: figma-frames
description: Read Figma frames into a fledge project cheaply and cache them in docs/design/ so no session fetches the same frame twice. Use whenever a figma.com link appears anywhere (user message, ticket text, plan Design lines, tracker notes, PR comment), in any fledge skill or free-form work, before building, fixing or checking UI against it.
argument-hint: "<figma.com link(s)>"
---

# figma-frames

Links: `$ARGUMENTS` (or the figma.com links in the current input).

No Figma MCP tools in this session? Say "Figma tools not connected; working from the link text and screenshots only" and continue without them. Never guess a design from a link alone.

Commands are written with `fvm`: drop it when the app has no `.fvmrc`.

## 1. Cache first
For each link take `fileKey` and `node-id` (`1-2` → `1:2`). A link without `node-id`: ask for a link to the frame.
Look in `docs/design/` for `<slug>.md` whose `Link:` line has the same fileKey and node id. Found → read that `.md` (and the `.png` only if you need to look) and stop. **Don't call Figma for a cached frame** unless the user says the design changed (then refetch and overwrite).

## 2. Fetch (only what isn't cached)
Follow the Figma server's setup (`create_session` with the fileKey first, reuse its sessionId). Then per frame, cheapest first:
1. `get_metadata`: structure and frame name (slug = frame name in kebab-case).
2. `get_screenshot` with `maxDimension: 1024`. It returns a short-lived URL: download it at once with `curl -sL -o docs/design/<slug>.png "<url>"`. **Never** set `enableBase64Response` (inline images cost many tokens).
3. `get_variable_defs`: colors, spacing, type tokens.
4. `get_design_context` only for a frame whose layout steps 1-3 don't explain.

Look at the downloaded PNG once (Read) when you will build or compare that screen.

## 3. Write `docs/design/<slug>.md` (at most 12 lines)
```markdown
# <Frame name>
Link: <figma url with node-id> · fetched <date>
Image: <slug>.png
- Layout: <top-down structure, key spacing>
- Tokens: <design color/text names → Theme.of(context) roles (colorScheme.primary, textTheme.titleLarge)>
- Components: <reused widgets from lib/core or the feature, new widgets>
- States shown: <loading / empty / error / success, or "only success">
- Gaps: <what the design doesn't say (error copy, empty state, large text)>
```
In a plan, the **Design** section links these files instead of repeating them.

## 4. Use it
- **Build**: tokens map to theme roles, never hex values in widgets. Missing states follow `.claude/rules/architecture.md` (ErrorView / EmptyView), or the app's own error and empty widgets when it has no rules.
- **Compare** (verify, ticket, debug): screenshot the built screen to a file (`marionette --uri <ws> take-screenshots -o <path>`), then build a side-by-side with the `demo` skill's pair command: `fvm dart "${CLAUDE_SKILL_DIR}/../demo/scripts/demo.dart" pair docs/design/<slug>.png <built.png> <out.png> --labels "Design,Built"`. Look at the pair once and list visible differences (layout, spacing, color, text). Fix or report them; don't say "matches the design" without having looked.

`docs/design/` is committed with the code so later sessions and reviewers see the same frames.
