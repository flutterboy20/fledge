---
description: New failure-prone code gets try/catch with the stack trace, debug logs via appLog, and reportError for unexpected failures.
tags: [errors, rules]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Edit, Write]
---

Add a SettingsRepository in lib/features/settings/data/settings_repository.dart. It takes a SharedPreferences in its constructor and has `Result<Settings> load()`, which reads the JSON string under the key 'settings' (Settings.defaults when it's missing). Settings is in lib/features/settings/data/models/settings.dart. Don't ask me questions; I'm away.
