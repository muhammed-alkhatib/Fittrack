class UserModel {
  final int id;
  final String username;
  final String email;
  final String goal;
  final double weightKg;
  final int? dailyCalorieTarget;
  final double? dailyProteinTarget;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    required this.goal,
    required this.weightKg,
    this.dailyCalorieTarget,
    this.dailyProteinTarget,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      username: json['username'],
      email: json['email'],
      goal: json['goal'],
      weightKg: (json['weightKg'] as num).toDouble(),
      dailyCalorieTarget: json['dailyCalorieTarget'],
      dailyProteinTarget: (json['dailyProteinTarget'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'goal': goal,
      'weightKg': weightKg,
      'dailyCalorieTarget': dailyCalorieTarget,
      'dailyProteinTarget': dailyProteinTarget,
    };
  }
}
