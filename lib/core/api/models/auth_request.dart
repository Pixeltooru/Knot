/// Запрос для логина
class LoginRequest {
  final String identifier;
  final String password;
  final String deviceId;
  final String deviceToken;
  final String? publicE2eKey;
  final String? region;

  LoginRequest({
    required this.identifier,
    required this.password,
    required this.deviceId,
    required this.deviceToken,
    this.publicE2eKey,
    this.region,
  });

  Map<String, dynamic> toJson() => {
    'identifier': identifier,
    'password': password,
    'device_id': deviceId,
    'device_token': deviceToken,
    if (publicE2eKey != null && publicE2eKey!.isNotEmpty) 'public_e2e_key': publicE2eKey,
    if (region != null && region!.isNotEmpty) 'region': region,
  };
}

/// Запрос для регистрации
class RegisterRequest {
  final String phone;
  final String name;
  final String nickname;
  final String password;
  final String deviceId;
  final String? publicE2eKey;
  final String region;

  RegisterRequest({
    required this.phone,
    required this.name,
    required this.nickname,
    required this.password,
    required this.deviceId,
    this.publicE2eKey,
    this.region = 'OTHER',
  });

  Map<String, dynamic> toJson() => {
    'phone': phone,
    'name': name,
    'nickname': nickname,
    'password': password,
    'device_id': deviceId,
    if (publicE2eKey != null && publicE2eKey!.isNotEmpty) 'public_e2e_key': publicE2eKey,
    'region': region,
  };
}

/// Запрос для обновления токена
class RefreshTokenRequest {
  final String identifier;
  final String deviceId;
  final String deviceToken;

  RefreshTokenRequest({
    required this.identifier,
    required this.deviceId,
    required this.deviceToken,
  });

  Map<String, dynamic> toJson() => {
    'identifier': identifier,
    'device_id': deviceId,
    'device_token': deviceToken,
  };
}
