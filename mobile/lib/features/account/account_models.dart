class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.avatarUrl,
    this.status = 'active',
    this.points = 0,
    this.checkinCount = 0,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      name: (json['name'] ?? 'Du khách').toString(),
      role: (json['role'] ?? 'user').toString().toLowerCase(),
      avatarUrl: _optionalText(json['avatarUrl'] ?? json['avatar_url']),
      status: (json['status'] ?? 'active').toString(),
      points: _toInt(json['points']),
      checkinCount: _toInt(json['checkinCount'] ?? json['checkin_count']),
    );
  }

  final String id;
  final String email;
  final String name;
  final String role;
  final String? avatarUrl;
  final String status;
  final int points;
  final int checkinCount;

  bool get isAdmin => role == 'admin';

  AuthUser copyWith({
    String? name,
    String? avatarUrl,
    int? points,
    int? checkinCount,
  }) {
    return AuthUser(
      id: id,
      email: email,
      name: name ?? this.name,
      role: role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      status: status,
      points: points ?? this.points,
      checkinCount: checkinCount ?? this.checkinCount,
    );
  }

  static String? _optionalText(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static int _toInt(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
}

class AuthSessionResult {
  const AuthSessionResult({
    required this.user,
    required this.accessToken,
    this.refreshToken,
  });

  factory AuthSessionResult.fromJson(Map<String, dynamic> json) {
    return AuthSessionResult(
      user: AuthUser.fromJson(json),
      accessToken: (json['accessToken'] ?? '').toString(),
      refreshToken: json['refreshToken'] as String?,
    );
  }

  final AuthUser user;
  final String accessToken;
  final String? refreshToken;
}

class LeaderboardUser {
  const LeaderboardUser({
    required this.id,
    required this.name,
    required this.points,
    required this.checkinCount,
    required this.rank,
    this.avatarUrl,
    this.role = 'user',
  });

  factory LeaderboardUser.fromJson(Map<String, dynamic> json) {
    return LeaderboardUser(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Du khách').toString(),
      avatarUrl: json['avatarUrl'] as String?,
      role: (json['role'] ?? 'user').toString(),
      points: (json['points'] as num?)?.toInt() ?? 0,
      checkinCount: (json['checkinCount'] as num?)?.toInt() ?? 0,
      rank: (json['rank'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String name;
  final String? avatarUrl;
  final String role;
  final int points;
  final int checkinCount;
  final int rank;
}
