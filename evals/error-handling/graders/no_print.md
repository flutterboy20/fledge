---
type: regex
target: { source: file, path: lib/features/settings/data/settings_repository.dart }
pattern: "(?<![\\w.])print\\(|developer\\.log\\("
match: not_contains
---
