import 'package:flutter/foundation.dart';

import 'json_fields.dart';

/// `content/app.json` has its own schema version, separate from the lesson
/// and project versions.
const int appConfigSchemaVersion = 1;

const Set<String> _keys = {'schemaVersion', 'premiumUrl'};

/// Whether [value] is an absolute https URL with a host.
bool isHttpsUrl(String value) {
  final uri = Uri.tryParse(value);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// App-wide settings bundled with the content.
@immutable
class AppConfig {
  const AppConfig({this.premiumUrl});

  factory AppConfig.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_keys);
    fields.schemaVersion(
      oldest: appConfigSchemaVersion,
      newest: appConfigSchemaVersion,
    );
    final url = fields.optionalString('premiumUrl');
    return AppConfig(premiumUrl: url != null && isHttpsUrl(url) ? url : null);
  }

  /// No premium URL: the certificate shows no "Get CodeMas AI".
  static const AppConfig none = AppConfig();

  /// Where "Get CodeMas AI" leads; null when unset or not a valid https URL.
  final String? premiumUrl;
}
