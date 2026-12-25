// @summary Unit tests for sign-up rules: identifier and username validation, SMS code extraction, age bands, age-appropriate setting defaults and STC-15 age profile rows.
// SG:ACC-01 — phone or email validation, username rules matching the gateway and SMS code extraction.
// SG:ACC-21 — date-of-birth age bands and age-appropriate defaults through the settings engine.
// SG:STC-15 — age profile row round trip for the date of birth and age settings view.
import 'package:flutter_test/flutter_test.dart';
import 'package:sargoshi/data/generated/sg_settings_catalog.g.dart';
import 'package:sargoshi/data/sg_signup_models.dart';

void main() {
  test('identifier validation matches the gateway phone and email rules', () {
    expect(sgValidateIdentifier('+923001234567', phone: true), isNull);
    expect(sgValidateIdentifier('+12345678', phone: true), isNull);
    expect(
      sgValidateIdentifier('03001234567', phone: true),
      SgIdentifierError.invalidPhone,
    );
    expect(
      sgValidateIdentifier('+123', phone: true),
      SgIdentifierError.invalidPhone,
    );
    expect(
      sgValidateIdentifier('  ', phone: true),
      SgIdentifierError.empty,
    );
    expect(
      sgValidateIdentifier('Test.User@Example.TEST', phone: false),
      isNull,
    );
    expect(
      sgValidateIdentifier('user@example', phone: false),
      SgIdentifierError.invalidEmail,
    );
    expect(
      sgValidateIdentifier('@example.test', phone: false),
      SgIdentifierError.invalidEmail,
    );
    expect(
      sgValidateIdentifier('user @example.test', phone: false),
      SgIdentifierError.invalidEmail,
    );
    expect(
      sgValidateIdentifier('', phone: false),
      SgIdentifierError.empty,
    );
  });

  test('username validation mirrors the gateway reserved and character rules', () {
    expect(sgValidateUsername('ali_123'), isNull);
    expect(sgValidateUsername('abc'), isNull);
    expect(sgValidateUsername('a'), SgUsernameError.length);
    expect(sgValidateUsername('a' * 33), SgUsernameError.length);
    expect(sgValidateUsername('Ali'), SgUsernameError.start);
    expect(sgValidateUsername('1ali'), SgUsernameError.start);
    expect(sgValidateUsername('ali-123'), SgUsernameError.characters);
    expect(sgValidateUsername('ali.b'), SgUsernameError.characters);
    expect(sgValidateUsername('admin'), SgUsernameError.reserved);
    expect(sgValidateUsername('support'), SgUsernameError.reserved);
    expect(sgValidateUsername(''), SgUsernameError.empty);
  });

  test('six-digit code extraction reads standalone runs from SMS bodies', () {
    expect(
      sgExtractSixDigitCode(
        '<#> Sargoshi code: 482913. Expires in 5 minutes. FA+9qCX9VSu',
      ),
      '482913',
    );
    expect(sgExtractSixDigitCode('Sargoshi code: 123456'), '123456');
    expect(sgExtractSixDigitCode('order 1234567 ignored'), isNull);
    expect(sgExtractSixDigitCode('first 123456 then 654321'), '123456');
    expect(sgExtractSixDigitCode('no digits here'), isNull);
  });

  test('age bands map dates of birth at the 13 and 16 year boundaries', () {
    final today = DateTime(2026, 12, 25);
    expect(sgAgeBandFor(DateTime(2014, 12, 25), today), SgAgeBand.under13);
    expect(sgAgeBandFor(DateTime(2013, 12, 26), today), SgAgeBand.under13);
    expect(sgAgeBandFor(DateTime(2013, 12, 25), today), SgAgeBand.age13to15);
    expect(sgAgeBandFor(DateTime(2011, 1, 1), today), SgAgeBand.age13to15);
    expect(sgAgeBandFor(DateTime(2010, 12, 25), today), SgAgeBand.age16over);
    expect(sgIiDateRoundTrip(DateTime(2008, 2, 29)), isTrue);
    expect(sgParseIsoDate('2001-02-30'), isNull);
  });

  test('age-appropriate defaults apply real setting ids for each band', () {
    final standard = SgSettingOverrides();
    sgApplyAgeDefaults(standard, SgAgeBand.age16over);
    expect(standard.changedIds(), isEmpty);

    // STB-03, STB-04 and STB-22 already default to Contacts, so the teen
    // band only changes STB-05; the child band also closes STB-22 to Nobody.
    final teen = SgSettingOverrides();
    sgApplyAgeDefaults(teen, SgAgeBand.age13to15);
    expect(teen.changedIds(), <String>{'STB-05'});
    expect(teen.resolve('STB-03').value, 'Contacts');
    expect(teen.resolve('STB-03').source, SgSettingValueSource.global);
    expect(teen.resolve('STB-04').value, 'Contacts');
    expect(teen.resolve('STB-05').value, 'Contacts');
    expect(teen.resolve('STB-22').value, 'Contacts');

    final child = SgSettingOverrides();
    sgApplyAgeDefaults(child, SgAgeBand.under13);
    expect(child.changedIds(), <String>{'STB-05', 'STB-22'});
    expect(child.resolve('STB-22').value, 'Nobody');
    expect(child.resolve('STB-04').value, 'Contacts');
    expect(sgSettingsById['STC-15']?.defaultValue, 'n/a');
    expect(sgSettingsById['STC-15']?.supports(SgSettingScope.global), isTrue);
    expect(sgSettingsById['STC-15']?.feature, 'ACC-21');
  });

  test('STC-15 age profile row serializes and reads back without the server', () {
    final profile = SgAgeProfile(
      dateOfBirth: '2012-05-06',
      ageBand: SgAgeBand.age13to15,
      overrides: sgAgeDefaultOverrides(SgAgeBand.age13to15),
      setAtMs: 1700000000000,
    );
    final row = SgAgeProfile.fromRow(
      dateOfBirth: profile.dateOfBirth,
      ageBand: profile.ageBand.wire,
      defaultsJson: profile.defaultsJson,
      setAtMs: profile.setAtMs,
    );
    expect(row.dateOfBirth, '2012-05-06');
    expect(row.ageBand, SgAgeBand.age13to15);
    expect(row.overrides.length, 4);
    expect(row.overrides.first.settingId, 'STB-03');
    expect(
      () => SgAgeProfile.fromRow(
        dateOfBirth: 'not-a-date',
        ageBand: '13_15',
        defaultsJson: '[]',
        setAtMs: 1,
      ),
      throwsFormatException,
    );
  });
}

bool sgIiDateRoundTrip(DateTime date) =>
    sgParseIsoDate(sgIsoDate(date)) == date;
