---
description: Reading cubit state in a view uses a BlocSelector/BlocBuilder wrapper, not context.watch or a state local in build.
tags: [ui, rules]
max_turns: 20
timeout_seconds: 600
allowed_tools: [Read, Glob, Grep, Edit, Write]
---

In lib/features/login/view/login_view.dart, while the LoginCubit state is LoginLoading, disable the submit button and show a small progress indicator inside it instead of the text. Don't ask me questions; I'm away.
