/// Compile-time configuration, injected with --dart-define.
class AppConfig {
  AppConfig._();

  static const _serverClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  /// OAuth *web* client ID from the Firebase project (Google Cloud console →
  /// Credentials). On some Android setups google_sign_in 7 only returns an
  /// idToken when this is provided explicitly:
  ///   flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=xxx.apps.googleusercontent.com
  static String? get googleServerClientId =>
      _serverClientId.isEmpty ? null : _serverClientId;
}
