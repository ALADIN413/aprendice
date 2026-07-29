class PairingCode {
  int? id;

  late String code;
  late String deviceId;
  late DateTime createdAt;
  late DateTime expiresAt;

  PairingCode();

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}
