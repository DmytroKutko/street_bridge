/// Whether a profile belongs to an anonymous guest or a registered account.
enum AccountType {
  guest,
  registered;

  /// Parses the backend `account_type` wire value, defaulting to [guest].
  static AccountType fromWire(String? value) =>
      value == 'registered' ? AccountType.registered : AccountType.guest;
}
