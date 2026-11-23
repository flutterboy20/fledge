# `.claude/fledge.json`: the stack profile

Written by `new-app` (fledge defaults) or `adapt` (detected from the app). Read by the rule-check hooks, `doctor` and the skills. Commit it with the app.

```json
{
  "version": 1,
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
| `checksOff` | check ids (`state-watch-in-build`, `dio-outside-core`, ...) | turned off by hand or by `adapt` with the user's OK. Ids are listed by `fvm dart <fledge>/hooks/check.dart --list` |

No file, or a file that doesn't parse: the hooks use the defaults above (fledge's own stack), and the session-start hook suggests `/fledge:adapt`.
