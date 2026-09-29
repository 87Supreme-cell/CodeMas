/// Typed, validating reads from decoded JSON.
///
/// Content ships inside the app, but it is still external data to the code
/// (MASVS-CODE-4), so every read checks its type and throws a
/// [FormatException] naming the bad field instead of failing later in the UI.
extension type const JsonFields(Map<String, Object?> _json) {
  String string(String key) {
    final value = _json[key];
    if (value is! String || value.isEmpty) {
      throw FormatException('"$key" must be a non-empty string', value);
    }
    return value;
  }

  String? optionalString(String key) {
    final value = _json[key];
    if (value == null) return null;
    if (value is! String) {
      throw FormatException('"$key" must be a string or null', value);
    }
    return value;
  }

  int integer(String key, {int min = 0}) {
    final value = _json[key];
    if (value is! int || value < min) {
      throw FormatException('"$key" must be an integer >= $min', value);
    }
    return value;
  }

  int? optionalInteger(String key, {int min = 0}) =>
      _json[key] == null ? null : integer(key, min: min);

  /// Whether [key] is present at all, even with a null value.
  bool has(String key) => _json.containsKey(key);

  /// Throws if the object has any key outside [allowed], so a misspelled or
  /// misplaced key fails loudly instead of being silently ignored.
  void onlyKeys(Set<String> allowed) {
    final unexpected = _json.keys.where((key) => !allowed.contains(key));
    if (unexpected.isEmpty) return;
    final names = unexpected.map((key) => '"$key"').join(', ');
    throw FormatException(
      'Unexpected key(s) $names; allowed: ${allowed.join(', ')}',
    );
  }

  bool boolean(String key) {
    final value = _json[key];
    if (value is! bool) {
      throw FormatException('"$key" must be true or false', value);
    }
    return value;
  }

  bool? optionalBoolean(String key) => _json[key] == null ? null : boolean(key);

  /// A required list of exactly [length] integers, each at least [min].
  List<int> integers(String key, {required int length, int min = 0}) {
    final value = _json[key];
    final isValid = value is List &&
        value.length == length &&
        value.every((item) => item is int && item >= min);
    if (!isValid) {
      throw FormatException('"$key" must hold $length integers >= $min', value);
    }
    return List.unmodifiable(value.cast<int>());
  }

  List<int>? optionalIntegers(String key, {required int length, int min = 0}) =>
      _json[key] == null ? null : integers(key, length: length, min: min);

  /// A required list of at least [minLength] integers, each at least [min].
  List<int> integerList(String key, {int minLength = 1, int min = 0}) {
    final value = _json[key];
    final isValid = value is List &&
        value.length >= minLength &&
        value.every((item) => item is int && item >= min);
    if (!isValid) {
      throw FormatException(
        '"$key" must hold at least $minLength integers >= $min',
        value,
      );
    }
    return List.unmodifiable(value.cast<int>());
  }

  List<JsonFields> objects(String key, {int minLength = 1}) {
    final value = _json[key];
    if (value is! List || value.length < minLength) {
      throw FormatException(
        '"$key" must be a list of at least $minLength objects',
        value,
      );
    }
    return [
      for (final item in value)
        if (item is Map<String, Object?>)
          JsonFields(item)
        else
          throw FormatException('"$key" must contain only objects', item),
    ];
  }

  JsonFields? optionalObject(String key) {
    final value = _json[key];
    if (value == null) return null;
    if (value is! Map<String, Object?>) {
      throw FormatException('"$key" must be an object or null', value);
    }
    return JsonFields(value);
  }

  JsonFields object(String key) {
    final value = optionalObject(key);
    if (value == null) {
      throw FormatException('"$key" must be an object', value);
    }
    return value;
  }

  List<String>? optionalStrings(String key) {
    final value = _json[key];
    if (value == null) return null;
    if (value is! List || value.any((item) => item is! String)) {
      throw FormatException('"$key" must be a list of strings', value);
    }
    return List.unmodifiable(value.cast<String>());
  }

  /// A required list of [minLength] to [maxLength] non-empty strings.
  List<String> strings(String key, {int minLength = 1, int? maxLength}) {
    final value = _json[key];
    final isValid = value is List &&
        value.length >= minLength &&
        (maxLength == null || value.length <= maxLength) &&
        value.every((item) => item is String && item.isNotEmpty);
    if (!isValid) {
      final count = maxLength == null
          ? 'at least $minLength'
          : '$minLength to $maxLength';
      throw FormatException('"$key" must hold $count non-empty strings', value);
    }
    return List.unmodifiable(value.cast<String>());
  }

  T oneOf<T extends Enum>(String key, List<T> values) {
    final name = string(key);
    for (final value in values) {
      if (value.name == name) return value;
    }
    throw FormatException(
      '"$key" must be one of ${values.map((v) => v.name).join(', ')}',
      name,
    );
  }

  /// Reads `schemaVersion`, which must be between [oldest] and [newest].
  int schemaVersion({required int oldest, required int newest}) {
    final version = integer('schemaVersion', min: 1);
    if (version < oldest || version > newest) {
      throw FormatException(
        'Unsupported schemaVersion $version; this app reads $oldest to $newest',
      );
    }
    return version;
  }
}
