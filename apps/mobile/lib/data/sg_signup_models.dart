// @summary Sign-up domain models and rules: identifier and username validation, one-time code extraction, age bands, age-appropriate setting defaults and route arguments.
// SG:ACC-01 — phone or email identifiers, username rules matching the gateway, six-digit code extraction and resend back-off.
// SG:ACC-21 — date-of-birth age bands and age-appropriate default settings.
// SG:STC-15 — date of birth and age settings profile model.
import 'dart:convert';
import 'dart:typed_data';

import 'generated/sg_settings_catalog.g.dart';

/// Delivery channel for a one-time code. Phone numbers use SMS or voice, email
/// addresses use email.
enum SgSignupChannel { sms, email, voice }

/// Resend back-off after a code is sent. A plain timer counts it down.
const Duration sgSignupResendBackoff = Duration(seconds: 30);

/// Validation outcomes for an identifier field.
enum SgIdentifierError { empty, invalidPhone, invalidEmail }

/// Validation outcomes for a username field.
enum SgUsernameError { empty, length, start, characters, reserved }

/// Usernames reserved by the gateway. Kept in the same order as the server.
const Set<String> sgReservedUsernames = <String>{
  'admin',
  'api',
  'bot',
  'channel',
  'everyone',
  'help',
  'here',
  'null',
  'official',
  'root',
  'sargoshi',
  'security',
  'staff',
  'support',
  'system',
  'undefined',
  'www',
};

/// Validates and normalizes nothing: the gateway trims identifiers itself and
/// returns the trimmed value in errors without echoing it.
SgIdentifierError? sgValidateIdentifier(
  String raw, {
  required bool phone,
}) {
  final value = raw.trim();
  if (value.isEmpty) return SgIdentifierError.empty;
  if (phone) {
    final match = RegExp(r'^\+[0-9]{8,15}$').hasMatch(value);
    return match ? null : SgIdentifierError.invalidPhone;
  }
  if (value.length > 254) return SgIdentifierError.invalidEmail;
  final parts = value.split('@');
  if (parts.length != 2) return SgIdentifierError.invalidEmail;
  final local = parts[0];
  final domain = parts[1];
  if (local.isEmpty ||
      domain.isEmpty ||
      domain.length > 253 ||
      !domain.contains('.') ||
      domain.startsWith('.') ||
      domain.endsWith('.')) {
    return SgIdentifierError.invalidEmail;
  }
  final localOk = RegExp(r'^[A-Za-z0-9._%+-]+$').hasMatch(local);
  final domainOk = RegExp(r'^[A-Za-z0-9.-]+$').hasMatch(domain);
  if (!localOk || !domainOk) return SgIdentifierError.invalidEmail;
  return null;
}

/// Validates a username exactly like the gateway: trimmed, 3 to 32 bytes,
/// lowercase ASCII start, then lowercase letters, digits or underscores.
SgUsernameError? sgValidateUsername(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return SgUsernameError.empty;
  if (value.length < 3 || value.length > 32) return SgUsernameError.length;
  final first = value.codeUnitAt(0);
  if (first < 0x61 || first > 0x7a) return SgUsernameError.start;
  for (final code in value.codeUnits) {
    final lower = code >= 0x61 && code <= 0x7a;
    final digit = code >= 0x30 && code <= 0x39;
    if (!lower && !digit && code != 0x5f) {
      return SgUsernameError.characters;
    }
  }
  if (sgReservedUsernames.contains(value)) return SgUsernameError.reserved;
  return null;
}

/// Reads the first standalone run of exactly six digits from an SMS body.
String? sgExtractSixDigitCode(String text) {
  var start = -1;
  for (var index = 0; index <= text.length; index++) {
    final isDigit =
        index < text.length && _isAsciiDigit(text.codeUnitAt(index));
    if (isDigit) {
      if (start < 0) start = index;
      continue;
    }
    if (start >= 0) {
      final length = index - start;
      if (length == 6) return text.substring(start, index);
      start = -1;
    }
  }
  return null;
}

bool _isAsciiDigit(int code) => code >= 0x30 && code <= 0x39;

/// Age bands stored on the server. The wire values match the gateway.
enum SgAgeBand {
  under13('under_13'),
  age13to15('13_15'),
  age16over('16_over');

  const SgAgeBand(this.wire);
  final String wire;

  static SgAgeBand fromWire(String value) => switch (value) {
    'under_13' => SgAgeBand.under13,
    '13_15' => SgAgeBand.age13to15,
    '16_over' => SgAgeBand.age16over,
    _ => throw FormatException('Unknown age band: $value'),
  };
}

/// Whole years between [dob] and [today].
int sgAgeInYears(DateTime dob, DateTime today) {
  var age = today.year - dob.year;
  if (today.month < dob.month ||
      (today.month == dob.month && today.day < dob.day)) {
    age--;
  }
  return age;
}

/// Maps a date of birth to one of the three server age bands.
SgAgeBand sgAgeBandFor(DateTime dob, DateTime today) {
  final age = sgAgeInYears(dob, today);
  if (age < 13) return SgAgeBand.under13;
  if (age < 16) return SgAgeBand.age13to15;
  return SgAgeBand.age16over;
}

/// ISO calendar date without time, used for the local date-of-birth row.
String sgIsoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Parses an ISO calendar date, or returns null for malformed input.
DateTime? sgParseIsoDate(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    return null;
  }
  return date;
}

/// One age-appropriate setting default applied through the settings engine.
class SgAgeDefaultOverride {
  const SgAgeDefaultOverride({required this.settingId, required this.value});
  final String settingId;
  final String value;
}

/// Defaults chosen for each age band. These are real setting ids from
/// `settings.csv` and apply through [SgSettingOverrides].
List<SgAgeDefaultOverride> sgAgeDefaultOverrides(SgAgeBand band) {
  return switch (band) {
    SgAgeBand.under13 => const <SgAgeDefaultOverride>[
      SgAgeDefaultOverride(settingId: 'STB-03', value: 'Contacts'),
      SgAgeDefaultOverride(settingId: 'STB-04', value: 'Contacts'),
      SgAgeDefaultOverride(settingId: 'STB-05', value: 'Contacts'),
      SgAgeDefaultOverride(settingId: 'STB-22', value: 'Nobody'),
    ],
    SgAgeBand.age13to15 => const <SgAgeDefaultOverride>[
      SgAgeDefaultOverride(settingId: 'STB-03', value: 'Contacts'),
      SgAgeDefaultOverride(settingId: 'STB-04', value: 'Contacts'),
      SgAgeDefaultOverride(settingId: 'STB-05', value: 'Contacts'),
      SgAgeDefaultOverride(settingId: 'STB-22', value: 'Contacts'),
    ],
    SgAgeBand.age16over => const <SgAgeDefaultOverride>[],
  };
}

/// Applies the age-band defaults to real settings overrides.
SgSettingOverrides sgApplyAgeDefaults(SgSettingOverrides overrides, SgAgeBand band) {
  for (final entry in sgAgeDefaultOverrides(band)) {
    overrides.setGlobal(entry.settingId, entry.value);
  }
  return overrides;
}

/// Local date of birth and age band. Never uploaded in full: the server gets
/// only the band.
class SgAgeProfile {
  const SgAgeProfile({
    required this.dateOfBirth,
    required this.ageBand,
    required this.overrides,
    required this.setAtMs,
  });

  final String dateOfBirth;
  final SgAgeBand ageBand;
  final List<SgAgeDefaultOverride> overrides;
  final int setAtMs;

  /// JSON stored in the encrypted age profile row for STC-15 view.
  String get defaultsJson => jsonEncode(<Map<String, String>>[
    for (final entry in overrides)
      <String, String>{'id': entry.settingId, 'value': entry.value},
  ]);

  static SgAgeProfile fromRow({
    required String dateOfBirth,
    required String ageBand,
    required String defaultsJson,
    required int setAtMs,
  }) {
    final parsed = sgParseIsoDate(dateOfBirth);
    if (parsed == null) {
      throw const FormatException('Stored date of birth is malformed');
    }
    final band = SgAgeBand.fromWire(ageBand);
    final overrides = <SgAgeDefaultOverride>[];
    final raw = jsonDecode(defaultsJson);
    if (raw is List) {
      for (final item in raw) {
        if (item is Map && item['id'] is String && item['value'] is String) {
          overrides.add(
            SgAgeDefaultOverride(
              settingId: item['id'] as String,
              value: item['value'] as String,
            ),
          );
        }
      }
    }
    return SgAgeProfile(
      dateOfBirth: sgIsoDate(parsed),
      ageBand: band,
      overrides: List<SgAgeDefaultOverride>.unmodifiable(overrides),
      setAtMs: setAtMs,
    );
  }
}

/// Signed-up account and device secrets kept locally after registration.
class SgSignupAccount {
  const SgSignupAccount({
    required this.username,
    required this.displayName,
    required this.accountId,
    required this.deviceId,
    required this.identitySecret,
    required this.prekeySecrets,
    required this.accessToken,
    required this.refreshToken,
  });

  final String username;
  final String displayName;
  final String accountId;
  final String deviceId;
  final Uint8List identitySecret;
  final Uint8List prekeySecrets;
  final String accessToken;
  final String refreshToken;

  @override
  String toString() => 'SgSignupAccount($username)';
}

/// Typed sign-up failures. No message carries an identifier, code or token.
enum SgSignupErrorKind {
  offline,
  rateLimited,
  invalidIdentifier,
  invalidCode,
  invalidUsername,
  usernameTaken,
  identifierInUse,
  ageBandLocked,
  invalidAgeBand,
  deliveryFailed,
  notConfigured,
  channelInvalid,
  permissionDenied,
  server,
  invalidResponse,
}

class SgSignupException implements Exception {
  const SgSignupException(this.kind, {this.retryAfterSeconds});

  final SgSignupErrorKind kind;
  final int? retryAfterSeconds;

  @override
  String toString() => 'SgSignupException(${kind.name})';
}

/// Route arguments passed between the four sign-up routes. They stay in
/// memory only and are never logged.
class SgVerifyArgs {
  const SgVerifyArgs({required this.identifier, required this.channel});
  final String identifier;
  final SgSignupChannel channel;
}

class SgUsernameArgs {
  const SgUsernameArgs({required this.registrationToken});
  final String registrationToken;
}

class SgAgeArgs {
  const SgAgeArgs({required this.account});
  final SgSignupAccount account;
}
