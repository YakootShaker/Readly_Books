/// Canonical Open Library Work ID normalizer (e.g. `/works/OL45804W` -> `OL45804W`).
class WorkId {
  const WorkId._();

  static final RegExp _validPattern = RegExp(r'^OL\d+W$');

  /// Normalizes [raw] by trimming whitespace and stripping a leading `/works/` prefix.
  /// Throws [FormatException] if the result is not a valid `OL<digits>W` ID.
  static String normalize(String raw) {
    var value = raw.trim();
    if (value.startsWith('/works/')) {
      value = value.substring('/works/'.length);
    } else if (value.startsWith('works/')) {
      value = value.substring('works/'.length);
    }
    if (value.contains('/') || !_validPattern.hasMatch(value)) {
      throw FormatException('Invalid Open Library WorkId: "$raw"');
    }
    return value;
  }

  /// Returns the normalized Work ID or `null` when [raw] is null/malformed.
  static String? tryNormalize(String? raw) {
    if (raw == null) return null;
    try {
      return normalize(raw);
    } on FormatException {
      return null;
    }
  }
}
