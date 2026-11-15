---
type: regex
target: { source: file, path: lib/features/login/view/login_view.dart }
pattern: "context\\s*\\.\\s*(watch|select)\\s*[<(]|=\\s*context\\.read<LoginCubit>\\(\\)\\.state"
match: not_contains
weight: 2
---
