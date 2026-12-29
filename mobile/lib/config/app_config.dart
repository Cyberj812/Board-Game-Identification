/// Build-time BGG credentials. Pass with:
/// `--dart-define=BGG_TOKEN=... --dart-define=BGG_USERNAME=...`
/// Empty defaults keep local and CI builds working when secrets are absent.
class AppConfig {
  static const String bggToken = String.fromEnvironment(
    'BGG_TOKEN',
    defaultValue: '',
  );
  static const String bggUsername = String.fromEnvironment(
    'BGG_USERNAME',
    defaultValue: '',
  );

  static bool get hasBuildToken => bggToken.trim().isNotEmpty;
  static bool get hasBuildUsername => bggUsername.trim().isNotEmpty;
}
