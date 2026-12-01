const List<String> profileAvatars = [
  'assets/placeholders/1.png',
  'assets/placeholders/2.png',
  'assets/placeholders/3.png',
  'assets/placeholders/4.png',
  'assets/placeholders/5.png',
  'assets/placeholders/6.png',
  'assets/placeholders/7.png',
  'assets/placeholders/8.png',
  'assets/placeholders/9.png',
  'assets/placeholders/10.png',
  'assets/placeholders/11.png',
  'assets/placeholders/12.png',
  'assets/placeholders/13.png',
  'assets/placeholders/14.png',
  'assets/placeholders/15.png',
  'assets/placeholders/16.png',
  'assets/placeholders/17.png',
  'assets/placeholders/18.png',
  'assets/placeholders/19.png',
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

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Invalid profile version');
    }
    final avatar = json['avatar'];
    if (avatar is! String || !profileAvatars.contains(avatar)) {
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
    final savedAvatar = values['selected_profile_avatar'];
    return UserProfile.fromJson({
      'version': 1,
      'avatar': savedAvatar is String && profileAvatars.contains(savedAvatar)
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
