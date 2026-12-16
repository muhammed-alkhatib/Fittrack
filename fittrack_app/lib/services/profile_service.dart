import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/body_measurement_model.dart';
import '../core/patterns/behavioral/body_fat_strategy.dart';

/// Creational Pattern: Singleton Pattern for Profile Service.
///
/// Manages profile identity state, body measurement history, and local persistence.
class ProfileService extends ChangeNotifier {
  static final ProfileService _instance = ProfileService._internal();
  factory ProfileService() => _instance;

  ProfileService._internal();

  static const String _storageKey = 'fittrack.user_profile.v1';
  final BodyFatStrategy _bodyFatStrategy = const DeurenbergBodyFatStrategy();

  UserProfileData _profileData = const UserProfileData();
  bool _isInitialized = false;

  UserProfileData get profileData => _profileData;
  BodyFatStrategy get bodyFatStrategy => _bodyFatStrategy;

  /// Loads the stored profile or creates local measurement history.
  Future<UserProfileData> initialize() async {
    if (_isInitialized) return _profileData;

    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_storageKey);
    if (jsonStr == null) {
      _profileData = _createSeedProfile();
      await _save();
    } else {
      final decoded = jsonDecode(jsonStr);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Saved profile data must be a JSON object.',
        );
      }
      _profileData = UserProfileData.fromJson(decoded);

      if (_profileData.username == 'Mert Yılmaz' &&
          _profileData.email == 'mertyilmaz@fittrack.com' &&
          _profileData.isLoggedIn) {
        _profileData = _profileData.copyWith(
          username: 'Sporcu Kullanıcı',
          email: '',
          isLoggedIn: false,
        );
        await _save();
      }
    }

    _isInitialized = true;
    notifyListeners();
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
    await initialize();
    await _updateProfile(updated);
  }

  /// Logs a new weight measurement entry and updates history.
  Future<void> addMeasurement({
    required double weightKg,
    required DateTime date,
    double? customBodyFat,
  }) async {
    await initialize();
    final bf =
        customBodyFat ??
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

    await _updateProfile(
      _profileData.copyWith(currentWeightKg: weightKg, history: updatedHistory),
    );
  }

  /// Updates profile identity details (avatar, username).
  Future<void> updateIdentity({
    String? username,
    String? avatarId,
    String? customAvatarPath,
    bool clearCustomAvatar = false,
  }) async {
    await initialize();
    await _updateProfile(
      _profileData.copyWith(
        username: username,
        avatarId: avatarId,
        customAvatarPath: customAvatarPath,
        clearCustomAvatar: clearCustomAvatar,
      ),
    );
  }

  /// Persists an authenticated profile identity without storing its password.
  Future<void> login({required String name, required String email}) async {
    await initialize();
    final normalizedName = name.trim();
    final normalizedEmail = email.trim();
    if (normalizedName.isEmpty || normalizedEmail.isEmpty) {
      throw ArgumentError('Name and email are required.');
    }

    await _updateProfile(
      _profileData.copyWith(
        username: normalizedName,
        email: normalizedEmail,
        isLoggedIn: true,
      ),
    );
  }

  /// Clears account session details while retaining local fitness data.
  Future<void> logout() async {
    await initialize();
    await _updateProfile(
      _profileData.copyWith(
        username: 'Sporcu Kullanıcı',
        email: '',
        isLoggedIn: false,
      ),
    );
  }

  Future<void> _updateProfile(UserProfileData updated) async {
    final previous = _profileData;
    _profileData = updated;
    try {
      await _save();
    } catch (_) {
      _profileData = previous;
      rethrow;
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      _storageKey,
      jsonEncode(_profileData.toJson()),
    );
    if (!saved) throw StateError('Could not save local profile data.');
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
      MeasurementEntry(date: now, weightKg: 75.0, bodyFatPercentage: 17.2),
    ];

    return UserProfileData(
      username: 'Sporcu Kullanıcı',
      email: '',
      avatarId: 'avatar_warrior',
      gender: UserGender.male,
      age: 26,
      heightCm: 180.0,
      currentWeightKg: 75.0,
      targetWeightKg: 72.0,
      isLoggedIn: false,
      history: seedHistory,
    );
  }
}
