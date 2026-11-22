import 'dart:collection';

import 'package:flutter/foundation.dart';

const _maxBreadcrumbs = 30;
final _breadcrumbs = ListQueue<String>(_maxBreadcrumbs);

/// Keeps [line] in memory as one of the last [_maxBreadcrumbs] app events.
/// `appLog` calls this in every build; `reportError` attaches the list to
/// each crash report, so a report shows what happened just before.
void addBreadcrumb(String line) {
  if (_breadcrumbs.length == _maxBreadcrumbs) _breadcrumbs.removeFirst();
  _breadcrumbs.addLast('${DateTime.now().toIso8601String()} $line');
}

/// The kept breadcrumbs, oldest first.
List<String> get breadcrumbs => List.unmodifiable(_breadcrumbs);

@visibleForTesting
void clearBreadcrumbs() => _breadcrumbs.clear();
