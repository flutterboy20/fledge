#!/usr/bin/env bash
set -euo pipefail
bash "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../_shared/scaffold_app.sh"

mkdir -p lib/features/settings/data/models
cat > lib/features/settings/data/models/settings.dart <<'DART'
class Settings {
  const Settings({required this.darkMode});

  factory Settings.fromJson(Map<String, dynamic> json) =>
      Settings(darkMode: json['darkMode'] as bool? ?? false);

  static const defaults = Settings(darkMode: false);

  final bool darkMode;

  Map<String, dynamic> toJson() => {'darkMode': darkMode};
}
DART
git add -A
git -c user.email=eval@fledge.test -c user.name=eval commit -qm "feat(settings): model"
