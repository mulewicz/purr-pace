const List<String> profileAvatars = [
  'assets/1.png',
  'assets/2.png',
  'assets/3.png',
  'assets/4.png',
  'assets/5.png',
  'assets/6.png',
  'assets/7.png',
  'assets/8.png',
  'assets/9.png',
  'assets/10.png',
  'assets/11.png',
  'assets/12.png',
  'assets/13.png',
  'assets/14.png',
  'assets/15.png',
  'assets/16.png',
  'assets/17.png',
  'assets/18.png',
  'assets/19.png',
];

class UserProfile {
  UserProfile(
      {String? selectedAvatar,
      this.displayName = '',
      this.email = '',
      this.age,
      this.heightCm,
      this.weightKg,
      List<String> healthGoals = const [],
      this.activityLevel,
      this.deviceChoice})
      : selectedAvatar = selectedAvatar ?? profileAvatars.first,
        healthGoals = List.unmodifiable(healthGoals);
  final String selectedAvatar;
  final String displayName;
  final String email;
  final int? age;
  final int? heightCm;
  final int? weightKg;
  final List<String> healthGoals;
  final String? activityLevel;
  final String? deviceChoice;

  UserProfile copyWith(
          {String? selectedAvatar,
          String? displayName,
          String? email,
          int? age,
          int? heightCm,
          int? weightKg,
          List<String>? healthGoals,
          String? activityLevel,
          String? deviceChoice}) =>
      UserProfile(
        selectedAvatar: selectedAvatar ?? this.selectedAvatar,
        displayName: displayName ?? this.displayName,
        email: email ?? this.email,
        age: age ?? this.age,
        heightCm: heightCm ?? this.heightCm,
        weightKg: weightKg ?? this.weightKg,
        healthGoals: healthGoals ?? this.healthGoals,
        activityLevel: activityLevel ?? this.activityLevel,
        deviceChoice: deviceChoice ?? this.deviceChoice,
      );

  Map<String, dynamic> toJson() => {
        'version': 1,
        'avatar': selectedAvatar,
        'name': displayName,
        'email': email,
        'age': age,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'healthGoals': healthGoals,
        'activityLevel': activityLevel,
        'deviceChoice': deviceChoice,
      };

  static String? _currentAvatarPath(Object? value) => value is String
      ? value.replaceFirst('assets/placeholders/', 'assets/')
      : null;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Invalid profile version');
    }
    final avatar = _currentAvatarPath(json['avatar']);
    if (avatar == null || !profileAvatars.contains(avatar)) {
      throw const FormatException('Invalid avatar');
    }
    final name = json['name'];
    final email = json['email'];
    final goals = json['healthGoals'];
    if (name is! String ||
        email is! String ||
        goals is! List ||
        goals.any((item) => item is! String)) {
      throw const FormatException('Invalid profile');
    }
    int? optionalInt(String key) {
      final value = json[key];
      if (value == null) return null;
      if (value is! int || value <= 0) {
        throw const FormatException('Invalid profile number');
      }
      return value;
    }

    String? optionalString(String key) {
      final value = json[key];
      if (value != null && value is! String) {
        throw const FormatException('Invalid profile field');
      }
      return value as String?;
    }

    return UserProfile(
        selectedAvatar: avatar,
        displayName: name,
        email: email,
        age: optionalInt('age'),
        heightCm: optionalInt('heightCm'),
        weightKg: optionalInt('weightKg'),
        healthGoals: goals.cast<String>(),
        activityLevel: optionalString('activityLevel'),
        deviceChoice: optionalString('deviceChoice'));
  }

  factory UserProfile.fromLegacy(Map<String, Object> values) {
    final savedAvatar = _currentAvatarPath(values['selected_profile_avatar']);
    return UserProfile.fromJson({
      'version': 1,
      'avatar': savedAvatar != null && profileAvatars.contains(savedAvatar)
          ? savedAvatar
          : profileAvatars.first,
      'name': values['profile_name'] ?? '',
      'email': values['profile_email'] ?? '',
      'age': values['profile_age'],
      'heightCm': values['profile_height'],
      'weightKg': values['profile_weight'],
      'healthGoals': values['profile_health_goals'] ?? <String>[],
      'activityLevel': values['profile_activity_level'],
      'deviceChoice': values['profile_device_choice'],
    });
  }
}
