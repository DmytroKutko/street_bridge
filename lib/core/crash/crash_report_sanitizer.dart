import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:street_bridge/core/auth/account_auth_models.dart';
import 'package:street_bridge/core/error/exceptions.dart';

/// Describes [error] for a crash report without personal data.
///
/// Known exceptions give only their type and code, because their messages can
/// quote backend texts, e-mails or JSON payloads. Programming [Error]s keep
/// their first line, without the offending value; anything else is reduced to
/// its type.
String describeErrorForReport(Object error) {
  final description = switch (error) {
    final ServerException e =>
      'ServerException(${e.code}, HTTP ${e.statusCode})',
    final AppException e => '${e.runtimeType}(${e.code})',
    final AccountAuthException e => 'AccountAuthException(${e.code})',
    final FirebaseException e => 'FirebaseException(${e.plugin}/${e.code})',
    final PlatformException e => 'PlatformException(${e.code})',
    // `source` holds the parsed text, e.g. a whole backend response.
    final FormatException e => 'FormatException: ${e.message}',
    final RangeError e => 'RangeError: $e',
    // `invalidValue` can be a card or a player name.
    final ArgumentError e => 'ArgumentError(${e.name}): ${e.message}',
    final Error e => '${e.runtimeType}: $e',
    final String message => message,
    _ => '${error.runtimeType}',
  };
  final cause = switch (error) {
    final AppException e => e.cause,
    final AccountAuthException e => e.cause,
    _ => null,
  };
  final safe = scrubReportText(description);
  return cause == null
      ? safe
      : '$safe caused by ${describeErrorForReport(cause)}';
}

const String _redacted = '<redacted>';

/// Order matters: e-mails and JWTs contain parts the later patterns match.
final List<RegExp> _personalData = [
  RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+'),
  RegExp(r'eyJ[\w-]+(\.[\w-]+)*'),
  RegExp('[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}', caseSensitive: false),
  // Realtime topics carry the Firebase UID or a table ID.
  RegExp(r'(?<=\b(user|table|hand):)[\w-]+'),
  RegExp(r'(?<=\bGuest_)\w+'),
  // Firebase UIDs and other opaque tokens: long and with at least one digit.
  RegExp(r'\b(?=[A-Za-z_-]*\d)[\w-]{20,}\b'),
];

/// Keeps the first line of [text] and hides e-mails, tokens and player, table
/// and guest identifiers.
String scrubReportText(String text) {
  final firstLine = text.trimLeft().split('\n').first.trimRight();
  return _personalData.fold(
    firstLine,
    (result, pattern) => result.replaceAll(pattern, _redacted),
  );
}
