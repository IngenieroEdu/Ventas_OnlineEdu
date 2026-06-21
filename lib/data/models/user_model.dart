class User {
  final String id;
  final String fullName;
  final String email;
  final String role; // 'admin' | 'customer'
  final bool isVerified;
  final int failedLoginAttempts;
  final bool isLocked;
  final String? provider; // null, 'google', 'apple'

  User({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.isVerified = false,
    this.failedLoginAttempts = 0,
    this.isLocked = false,
    this.provider,
  });

  User copyWith({
    String? id,
    String? fullName,
    String? email,
    String? role,
    bool? isVerified,
    int? failedLoginAttempts,
    bool? isLocked,
    String? provider,
  }) {
    return User(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
      isVerified: isVerified ?? this.isVerified,
      failedLoginAttempts: failedLoginAttempts ?? this.failedLoginAttempts,
      isLocked: isLocked ?? this.isLocked,
      provider: provider ?? this.provider,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email,
      'role': role,
      'isVerified': isVerified,
      'failedLoginAttempts': failedLoginAttempts,
      'isLocked': isLocked,
      'provider': provider,
    };
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      fullName: json['fullName'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
      isVerified: json['isVerified'] as bool? ?? false,
      failedLoginAttempts: json['failedLoginAttempts'] as int? ?? 0,
      isLocked: json['isLocked'] as bool? ?? false,
      provider: json['provider'] as String?,
    );
  }
}
