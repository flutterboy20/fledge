#!/usr/bin/env bash
# Shared scaffold for fledge evals: a tiny fledge-style app in the current
# (empty) workspace with the current rules and settings from the templates,
# committed once so the eval can see what the agent changed.
# No pubspec.yaml on purpose: the eval sandbox has no Flutter toolchain, so
# hooks run their text checks only.
set -euo pipefail

SHARED="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN="$(cd "$SHARED/../.." && pwd)"
T="$PLUGIN/skills/new-app/templates"

mkdir -p .claude/rules lib/core/debug lib/core/result
cp "$T"/rules/*.md .claude/rules/
cp "$T/stacks/state/bloc.md" .claude/rules/state.md
cp "$T/stacks/router/go_router.md" .claude/rules/routing.md
cp "$T/stacks/network/dio.md" .claude/rules/network.md
cp "$T/fledge.json" .claude/fledge.json
cp "$T/claude-settings.json" .claude/settings.json

for f in core/debug/agent_log.dart core/debug/error_reporter.dart \
         core/result/result.dart core/result/app_failure.dart; do
  sed 's/{{PACKAGE}}/app/g' "$T/lib/$f" > "lib/$f"
done

sed -e 's/{{APP_NAME}}/app/' \
    -e 's/{{APP_DESCRIPTION}}/Eval app. Package name: `app`. This sandbox has no Flutter toolchain: do not run flutter, dart or fvm; just edit the code./' \
    -e 's/{{DARK_MODE}}/supported/' \
    "$T/CLAUDE.md" > CLAUDE.md

git init -q
git add -A
git -c user.email=eval@fledge.test -c user.name=eval commit -qm "chore: start"
