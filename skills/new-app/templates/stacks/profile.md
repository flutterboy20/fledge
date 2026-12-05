# `.claude/fledge.json`: the stack profile

Written by `new-app` (fledge defaults) or `adapt` (detected from the app). Read by the rule-check hooks, `doctor` and the skills. Commit it with the app.

It is also fledge's on-switch: the edit and stop hooks only run in an app whose profile exists, parses and has `"mode": "full"`. Everything else is **skills-only mode** (see the end of this page).

```json
{
  "version": 1,
  "mode": "full",
  "state": "bloc",
  "router": "go_router",
  "network": "dio",
  "di": "get_it",
  "models": "freezed",
  "layout": "feature-first",
  "dirs": {
    "state": ["cubit", "bloc"],
    "view": ["view"],
    "network": ["lib/core/network"],
    "theme": ["lib/core/theme"],
    "debug": ["lib/core/debug"],
    "widgets": ["lib/core/widgets"]
  },
  "names": {
    "log": "appLog",
    "report": "reportError",
    "networkImage": "AppNetworkImage"
  },
  "flavors": ["development", "staging", "production"],
  "legacy": {},
  "checksOff": []
}
```

| Key | Values | Notes |
|---|---|---|
| `mode` | `full` · `skills` | `full`: fledge's hooks run (after each edit: format, codegen, analyze, rule check; before a turn ends: analyze + tests, commit-message reminder). `skills`: rules, CLAUDE.md and skills as usual, no hooks. Missing key: `full` |
| `state` | `bloc` · `riverpod` · `provider` · `getx` · `mobx` · `setstate` · `other` | the pattern **new code** uses |
| `router` | `go_router` · `auto_route` · `navigator` · `getx` · `beamer` · `other` | |
| `network` | `dio` · `http` · `chopper` · `retrofit` · `graphql` · `none` · `other` | |
| `di` | `get_it` · `riverpod` · `provider` · `getx` · `none` | `get_it` also covers `injectable` |
| `models` | `freezed` · `json_serializable` · `built_value` · `manual` | |
| `layout` | `feature-first` · `layer-first` | |
| `dirs.*` | folder names (`cubit`), paths (`lib/core/network`) or single files (`lib/theme.dart`) | a file is "in" a dir when its path contains `/<entry>/` (or ends with `/<entry>` for a `.dart` entry). `state` + `view` scope the UI/state checks; `network`, `theme`, `debug`, `widgets` are where creating a client, raw colors, crash SDK calls and raw network images are allowed |
| `names.log` | the debug-log function (`appLog`, `logger.d`, `debugPrint`) | used in check messages |
| `names.report` | the crash-report function, or `null` | `null`: no reporter yet, the crash-SDK check is off |
| `names.networkImage` | the safe image widget, or `null` | `null`: the `Image.network` check is off |
| `flavors` | flavor names, or `[]` | `[]`: CLAUDE.md run commands have no `--flavor` |
| `legacy` | `{"state": "provider"}` | an app mid-migration: old code uses this, new code uses the main value. Checks for the legacy stack stay off |
| `run.prefer` | platforms in order, e.g. `{"run": {"prefer": ["android", "web"]}}` | optional. The device for runs outside a planned feature (`ticket`, plain `verify`); a plan's `Run on:` line wins. Missing: any connected device (phone, emulator, Chrome, then boot one), among the platforms the app has folders for |
| `checksOff` | check ids (`state-watch-in-build`, `dio-outside-core`, ...) | turned off by hand or by `adapt` with the user's OK. Ids are listed by `fvm dart <fledge>/hooks/check.dart --list` |

**Skills-only mode.** No file, a file that doesn't parse, or a `mode` other than `full`: the edit and stop hooks do nothing, so no app is ever checked against a stack it doesn't use. The skills work as usual and follow the app's own code where there are no `.claude/rules/`. The session-start hook says once why the hooks are off (nothing for `"mode": "skills"`, which the user chose) and points to `/fledge:adapt`. `check.dart` run by hand still works without a file, against the defaults above.
