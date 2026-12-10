import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Helpers around the current platform for install decisions.
///
/// Uses `flutter/foundation` instead of `dart:io` so the store also
/// compiles for the web (browser reports `web`).
abstract final class PlatformInfo {
  /// Current platform id: `android`, `ios`, `windows`, `macos`, `linux`,
  /// or `web` when running in a browser.
  static String get current {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.windows => 'windows',
      TargetPlatform.linux => 'linux',
      TargetPlatform.fuchsia => 'linux', // closest install target
    };
  }

  /// Display label for a platform id.
  static String label(String platform) => switch (platform) {
    'android' => 'Android',
    'ios' => 'iOS',
    'windows' => 'Windows',
    'macos' => 'macOS',
    'linux' => 'Linux',
    'web' => 'Web',
    _ => platform,
  };

  /// Icon name for a platform id.
  static String iconFor(String platform) => switch (platform) {
    'android' => 'android',
    'ios' => 'phone_iphone',
    'windows' => 'windows',
    'macos' => 'desktop_mac',
    'linux' => 'terminal',
    'web' => 'language',
    _ => 'devices',
  };

  /// True on iOS, where listings are visible but installation is never
  /// claimed — the button opens the GitHub source / TestFlight instead.
  static bool get isIOS => current == 'ios';

  /// True on Android (Play-Store-style store behaviour).
  static bool get isAndroid => current == 'android';
}
