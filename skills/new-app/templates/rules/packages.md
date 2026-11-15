---
paths:
  - "lib/**"
  - "test/**"
  - "pubspec.yaml"
---

# Packages and current API docs

Don't fetch docs by default: you know the stack's common APIs. Look up the real API **only** when one of these happens:
- a package is being added (pick it: Dart MCP `pub_dev_search`; check score, maintenance, null safety, platforms)
- the version in `pubspec.lock` is a newer major than the API you're about to use
- the analyzer says a method, getter or named parameter doesn't exist on a package type (you guessed wrong; don't guess twice)
- the user asks

Cheapest source first, stop as soon as you know:
1. **Installed source** (exact pinned version, offline): Dart MCP `lsp` (`command: hover` or `signatureHelp` at the symbol's line/column, `resolveWorkspaceSymbol` to find it), or `read_package_uris` for one `package:<name>/...` file. Or open the pub cache: `%LOCALAPPDATA%\Pub\Cache\hosted\pub.dev\<pkg>-<version>\lib` (Windows), `~/.pub-cache/hosted/pub.dev/<pkg>-<version>/lib` (macOS/Linux). Grep for the symbol; don't read whole files.
2. **Context7**, for guides and usage patterns the source doesn't show: `resolve-library-id` once (write the id in Notes below so it's never resolved again), then `query-docs` with that id, `language: "dart"` and one narrow question ("go_router 17 redirect with async auth check", not "go_router docs"). One call per question; it has no size limit, so a vague query returns pages of text.
3. The package's pub.dev page or changelog (migration notes between majors).

Write each surprise as one line under "Notes" below (through the Learn step, with the user's OK), so it is never looked up twice.

Adding a package: `fvm flutter pub add <name>` (let pub pick the version), then say why in one line in the plan's Decisions. Prefer the SDK or an existing dependency over a new one.

## Keep tool output small
Every tool result stays in context for the rest of the session. Prefer the call with the smallest answer:
- Analyze and tests: the CLI (`fvm flutter analyze`, `fvm flutter test <file>`), not Dart MCP `analyze_files` / `run_tests` over the whole project.
- Widget tree: Marionette `get_interactive_elements` (with `ancestor_keys` on busy screens) first. Dart MCP `widget_inspector` `getWidgetTree` only with `summaryOnly: true`.
- Screenshots: save to a file (`marionette ... take-screenshots -o <path>`, or `inline: false`) and Read the one you need. Figma: `get_screenshot` URL + `curl`, never base64 (`figma-frames` skill).
- Logs: `get_logs` / `get_app_logs` once after a walk, not after every tap.

## Notes
<!-- package@major: what differs from what you'd expect. One line each. -->
