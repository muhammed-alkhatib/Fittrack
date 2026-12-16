import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fittrack_app/services/profile_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('persists login and clears only session data on logout', () async {
    SharedPreferences.setMockInitialValues({});
    final service = ProfileService();
    await service.initialize();
    await service.addMeasurement(
      weightKg: 74.5,
      date: DateTime(2026, 12, 16),
      customBodyFat: 18.2,
    );

    await service.login(name: 'Ada Sporcu', email: 'ada@example.com');
    final preferences = await SharedPreferences.getInstance();
    final loggedInProfile = jsonDecode(
      preferences.getString('fittrack.user_profile.v1')!,
    ) as Map<String, dynamic>;
    expect(loggedInProfile['username'], 'Ada Sporcu');
    expect(loggedInProfile['email'], 'ada@example.com');
    expect(loggedInProfile['isLoggedIn'], isTrue);
    expect(loggedInProfile.containsKey('password'), isFalse);

    final historyBeforeLogout = service.profileData.history;
    await service.logout();

    expect(service.profileData.isLoggedIn, isFalse);
    expect(service.profileData.username, 'Sporcu Kullanıcı');
    expect(service.profileData.email, isEmpty);
    expect(service.profileData.history, historyBeforeLogout);
    expect(service.profileData.currentWeightKg, 74.5);

    final loggedOutProfile = jsonDecode(
      preferences.getString('fittrack.user_profile.v1')!,
    ) as Map<String, dynamic>;
    expect(loggedOutProfile['isLoggedIn'], isFalse);
    expect(loggedOutProfile['email'], isEmpty);
    expect(loggedOutProfile['history'], hasLength(historyBeforeLogout.length));
  });
}
