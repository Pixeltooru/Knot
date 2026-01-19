/// Ответ от сервера при логине/регистрации
class AuthResponse {
  final String accessToken;
  final String? refreshToken;
  final int expiresIn;
  final String userId;
  final String deviceToken;
  final Map<String, dynamic>? user;

  AuthResponse({
    required this.accessToken,
    this.refreshToken,
    required this.expiresIn,
    required this.userId,
    required this.deviceToken,
    this.user,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      accessToken: json['access_token'] ?? json['token'] ?? '',
      refreshToken: json['refresh_token'],
      expiresIn: json['expires_in'] ?? 604800, // 7 дней по умолчанию
      userId: json['user_id'] ?? json['id'] ?? '',
      deviceToken: json['device_token'] ?? '',
      user: json['user'],
    );
  }

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    if (refreshToken != null) 'refresh_token': refreshToken,
    'expires_in': expiresIn,
    'user_id': userId,
    'device_token': deviceToken,
    if (user != null) 'user': user,
  };
}

/// Ответ от сервера при обновлении токена
class RefreshTokenResponse {
  final String accessToken;
  final int expiresIn;

  RefreshTokenResponse({
    required this.accessToken,
    required this.expiresIn,
  });

  factory RefreshTokenResponse.fromJson(Map<String, dynamic> json) {
    return RefreshTokenResponse(
      accessToken: json['access_token'] ?? json['token'] ?? '',
      expiresIn: json['expires_in'] ?? 604800,
    );
  }

  Map<String, dynamic> toJson() => {
    'access_token': accessToken,
    'expires_in': expiresIn,
  };
}

/// Ответ от сервера при валидации сессии
class SessionValidationResponse {
  final String userId;
  final DateTime createdAt;
  final bool isValid;

  SessionValidationResponse({
    required this.userId,
    required this.createdAt,
    required this.isValid,
  });

  factory SessionValidationResponse.fromJson(Map<String, dynamic> json) {
    return SessionValidationResponse(
      userId: json['user_id'] ?? '',
      createdAt: json['created_at'] != null 
        ? DateTime.parse(json['created_at'])
        : DateTime.now(),
      isValid: json['is_valid'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'created_at': createdAt.toIso8601String(),
    'is_valid': isValid,
  };
}
