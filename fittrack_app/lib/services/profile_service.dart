import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/body_measurement_model.dart';
import '../core/patterns/behavioral/body_fat_strategy.dart';

/// Creational Pattern: Singleton Pattern for Profile Service.
///
/// Manages profile identity state, body measurement history, and local persistence.
class ProfileService {
  static final ProfileService _instance = ProfileService._internal();
  factory ProfileService() => _instance;

  ProfileService._internal();

  static const String _storageKey = 'fittrack.user_profile.v1';
  final BodyFatStrategy _bodyFatStrategy = const DeurenbergBodyFatStrategy();

  UserProfileData _profileData = const UserProfileData();
  bool _isInitialized = false;

  UserProfileData get profileData => _profileData;
  BodyFatStrategy get bodyFatStrategy => _bodyFatStrategy;

  /// Loads stored profile or populates with realistic seed data.
  Future<UserProfileData> initialize() async {
    if (_isInitialized) return _profileData;

    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_storageKey);

      if (jsonStr != null) {
        final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
        _profileData = UserProfileData.fromJson(decoded);
      } else {
        _profileData = _createSeedProfile();
        await _save();
      }
    } catch (_) {
      _profileData = _createSeedProfile();
    }

    _isInitialized = true;
    return _profileData;
  }

  /// Calculates estimated body fat % using active BodyFatStrategy.
  double computeBodyFat({
    double? weightKg,
    double? heightCm,
    int? age,
    UserGender? gender,
  }) {
    return _bodyFatStrategy.calculateBodyFat(
      weightKg: weightKg ?? _profileData.currentWeightKg,
      heightCm: heightCm ?? _profileData.heightCm,
      age: age ?? _profileData.age,
      gender: gender ?? _profileData.gender,
    );
  }

  /// Saves updated profile data to SharedPreferences.
  Future<void> saveProfile(UserProfileData updated) async {
    _profileData = updated;
    await _save();
  }

  /// Logs a new weight measurement entry and updates history.
  Future<void> addMeasurement({
    required double weightKg,
    required DateTime date,
    double? customBodyFat,
  }) async {
    final bf = customBodyFat ??
        computeBodyFat(
          weightKg: weightKg,
          heightCm: _profileData.heightCm,
          age: _profileData.age,
          gender: _profileData.gender,
        );

    final newEntry = MeasurementEntry(
      date: date,
      weightKg: weightKg,
      bodyFatPercentage: bf,
    );

    final updatedHistory = List<MeasurementEntry>.from(_profileData.history)
      ..add(newEntry);

    _profileData = _profileData.copyWith(
      currentWeightKg: weightKg,
      history: updatedHistory,
    );

    await _save();
  }

  /// Updates profile identity details (avatar, username).
  Future<void> updateIdentity({
    String? username,
    String? avatarId,
    String? customAvatarPath,
    bool clearCustomAvatar = false,
  }) async {
    _profileData = _profileData.copyWith(
      username: username,
      avatarId: avatarId,
      customAvatarPath: customAvatarPath,
      clearCustomAvatar: clearCustomAvatar,
    );
    await _save();
  }

  /// Toggles local authentication status.
  Future<void> toggleLogin(bool loggedIn) async {
    _profileData = _profileData.copyWith(isLoggedIn: loggedIn);
    await _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(_profileData.toJson()));
    } catch (_) {}
  }

  UserProfileData _createSeedProfile() {
    final now = DateTime.now();
    final seedHistory = [
      MeasurementEntry(
        date: now.subtract(const Duration(days: 28)),
        weightKg: 78.5,
        bodyFatPercentage: 19.8,
      ),
      MeasurementEntry(
        date: now.subtract(const Duration(days: 21)),
        weightKg: 77.6,
        bodyFatPercentage: 19.1,
      ),
      MeasurementEntry(
        date: now.subtract(const Duration(days: 14)),
        weightKg: 76.8,
        bodyFatPercentage: 18.4,
      ),
      MeasurementEntry(
        date: now.subtract(const Duration(days: 7)),
        weightKg: 75.9,
        bodyFatPercentage: 17.8,
      ),
      MeasurementEntry(
        date: now,
        weightKg: 75.0,
        bodyFatPercentage: 17.2,
      ),
    ];

    return UserProfileData(
      username: 'Mert Yılmaz',
      email: 'mertyilmaz@fittrack.com',
      avatarId: 'avatar_warrior',
      gender: UserGender.male,
      age: 26,
      heightCm: 180.0,
      currentWeightKg: 75.0,
      targetWeightKg: 72.0,
      isLoggedIn: true,
      history: seedHistory,
    );
  }
}
