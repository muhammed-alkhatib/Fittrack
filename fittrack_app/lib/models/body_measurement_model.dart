class MeasurementEntry {
  final DateTime date;
  final double weightKg;
  final double bodyFatPercentage;

  const MeasurementEntry({
    required this.date,
    required this.weightKg,
    required this.bodyFatPercentage,
  });

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'weightKg': weightKg,
    'bodyFatPercentage': bodyFatPercentage,
  };

  factory MeasurementEntry.fromJson(Map<String, dynamic> json) {
    return MeasurementEntry(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 70.0,
      bodyFatPercentage:
          (json['bodyFatPercentage'] as num?)?.toDouble() ?? 15.0,
    );
  }
}

enum UserGender {
  male('Erkek'),
  female('Kadın');

  final String label;
  const UserGender(this.label);

  static UserGender fromString(String? val) {
    if (val?.toLowerCase() == 'kadın' || val?.toLowerCase() == 'female') {
      return UserGender.female;
    }
    return UserGender.male;
  }
}

class UserProfileData {
  final String username;
  final String email;
  final String avatarId;
  final String? customAvatarPath;
  final UserGender gender;
  final int age;
  final double heightCm;
  final double currentWeightKg;
  final double targetWeightKg;
  final bool isLoggedIn;
  final List<MeasurementEntry> history;

  const UserProfileData({
    this.username = 'Sporcu Kullanıcı',
    this.email = '',
    this.avatarId = 'avatar_warrior',
    this.customAvatarPath,
    this.gender = UserGender.male,
    this.age = 25,
    this.heightCm = 178.0,
    this.currentWeightKg = 75.0,
    this.targetWeightKg = 72.0,
    this.isLoggedIn = false,
    this.history = const [],
  });

  UserProfileData copyWith({
    String? username,
    String? email,
    String? avatarId,
    String? customAvatarPath,
    bool clearCustomAvatar = false,
    UserGender? gender,
    int? age,
    double? heightCm,
    double? currentWeightKg,
    double? targetWeightKg,
    bool? isLoggedIn,
    List<MeasurementEntry>? history,
  }) {
    return UserProfileData(
      username: username ?? this.username,
      email: email ?? this.email,
      avatarId: avatarId ?? this.avatarId,
      customAvatarPath: clearCustomAvatar
          ? null
          : (customAvatarPath ?? this.customAvatarPath),
      gender: gender ?? this.gender,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      currentWeightKg: currentWeightKg ?? this.currentWeightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      history: history ?? this.history,
    );
  }

  Map<String, dynamic> toJson() => {
    'username': username,
    'email': email,
    'avatarId': avatarId,
    'customAvatarPath': customAvatarPath,
    'gender': gender.name,
    'age': age,
    'heightCm': heightCm,
    'currentWeightKg': currentWeightKg,
    'targetWeightKg': targetWeightKg,
    'isLoggedIn': isLoggedIn,
    'history': history.map((e) => e.toJson()).toList(),
  };

  factory UserProfileData.fromJson(Map<String, dynamic> json) {
    return UserProfileData(
      username: json['username'] as String? ?? 'Sporcu Kullanıcı',
      email: json['email'] as String? ?? 'sporcu@fittrack.com',
      avatarId: json['avatarId'] as String? ?? 'avatar_warrior',
      customAvatarPath: json['customAvatarPath'] as String?,
      gender: UserGender.fromString(json['gender'] as String?),
      age: (json['age'] as num?)?.toInt() ?? 25,
      heightCm: (json['heightCm'] as num?)?.toDouble() ?? 178.0,
      currentWeightKg: (json['currentWeightKg'] as num?)?.toDouble() ?? 75.0,
      targetWeightKg: (json['targetWeightKg'] as num?)?.toDouble() ?? 72.0,
      isLoggedIn: json['isLoggedIn'] as bool? ?? false,
      history:
          (json['history'] as List<dynamic>?)
              ?.map((e) => MeasurementEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
