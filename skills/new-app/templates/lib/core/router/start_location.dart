/// Where the app opens: [startRoute] (`--dart-define=START_ROUTE=/orders/42`)
/// in debug builds, so verify and demo can open a deep screen straight away;
/// [home] otherwise. A release build always opens [home].
String startLocation(
  String startRoute, {
  required bool debug,
  required String home,
}) => debug && startRoute.startsWith('/') ? startRoute : home;
