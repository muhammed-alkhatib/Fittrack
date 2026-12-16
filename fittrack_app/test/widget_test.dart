import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fittrack_app/main.dart';
import 'package:fittrack_app/providers/workout_provider.dart';
import 'package:fittrack_app/services/local_fitness_store.dart';

void main() {
  testWidgets('FitTrack navigation, muscle heatmap, and Beslenme sticky note', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LocalFitnessStore.create();

    await tester.pumpWidget(MyApp(localFitnessStore: store));
    await tester.pumpAndSettle();

    expect(find.text('Antrenmanlar'), findsWidgets);
    expect(find.text('Koşu'), findsOneWidget);
    expect(find.text('Beslenme'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    final diagram = find.byKey(const ValueKey('muscle-diagram'));
    await tester.scrollUntilVisible(
      diagram,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Karın'), findsOneWidget);
    expect(find.text('Yan Karın'), findsOneWidget);
    expect(find.text('Biceps'), findsOneWidget);

    var diagramRect = tester.getRect(diagram);
    var diagramSize = tester.getSize(diagram);
    final provider = tester.element(diagram).read<WorkoutProvider>();

    await tester.tapAt(
      _musclePoint(
        diagramRect,
        diagramSize,
        normalizedPoint: const Offset(0.21, 0.35),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.muscleGroup, 'Biceps');

    await _switchMuscleView(tester, diagram, 'Arka');
    expect(find.text('Trapez'), findsOneWidget);
    diagramRect = tester.getRect(diagram);
    diagramSize = tester.getSize(diagram);
    await tester.tapAt(
      _musclePoint(
        diagramRect,
        diagramSize,
        normalizedPoint: const Offset(0.21, 0.35),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.muscleGroup, 'Triceps');

    await _switchMuscleView(tester, diagram, 'Ön');
    diagramRect = tester.getRect(diagram);
    diagramSize = tester.getSize(diagram);
    await tester.tapAt(
      _musclePoint(
        diagramRect,
        diagramSize,
        normalizedPoint: const Offset(0.42, 0.69),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.muscleGroup, 'Quads');

    await tester.tapAt(
      _musclePoint(
        diagramRect,
        diagramSize,
        normalizedPoint: const Offset(0.45, 0.43),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.muscleGroup, 'Abs');

    await tester.tapAt(
      _musclePoint(
        diagramRect,
        diagramSize,
        normalizedPoint: const Offset(0.38, 0.47),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.muscleGroup, 'Obliques');

    await _switchMuscleView(tester, diagram, 'Arka');
    diagramRect = tester.getRect(diagram);
    diagramSize = tester.getSize(diagram);
    await tester.tapAt(
      _musclePoint(
        diagramRect,
        diagramSize,
        normalizedPoint: const Offset(0.42, 0.69),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.muscleGroup, 'Hamstrings');

    // Switch to Beslenme tab and verify Daily Sticky Note (Not) & History
    await tester.tap(find.text('Beslenme').last);
    await tester.pumpAndSettle();
    expect(find.text('Günlük Not'), findsOneWidget);
    expect(find.text('Kalori'), findsOneWidget);
    expect(find.text('Protein'), findsOneWidget);

    await tester.tap(find.text('Günlük Not'));
    await tester.pumpAndSettle();
    final noteField = find.byType(TextField).first;
    await tester.ensureVisible(noteField);
    await tester.pumpAndSettle();
    await tester.enterText(noteField, '3L su ve yüksek protein hedefi');
    final saveNoteBtn = find.text('Notu Kaydet');
    await tester.ensureVisible(saveNoteBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveNoteBtn);
    await tester.pumpAndSettle();

    expect(find.textContaining('3L su'), findsWidgets);
  });

  testWidgets('Profile shows measurements and supports demo login', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LocalFitnessStore.create();

    await tester.pumpWidget(MyApp(localFitnessStore: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil').last);
    await tester.pumpAndSettle();
    expect(find.text('Vücut Ölçüleri & Yağ Oranı'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Kilo ve Yağ Oranı Değişimi'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tümü'), findsOneWidget);
    expect(find.text('Kilo'), findsOneWidget);
    expect(find.text('Yağ Oranı'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Yerel Mod'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Yerel Mod'), findsOneWidget);
    await tester.tap(find.text('Giriş Yap').last);
    await tester.pumpAndSettle();
    expect(find.text('Giriş Yap'), findsWidgets);

    await tester.tap(find.text('Deneme hesabıyla hızlı giriş'));
    await tester.pumpAndSettle();
    expect(find.text('Oturum Açık'), findsOneWidget);
    expect(find.text('demo@fittrack.app'), findsOneWidget);

    await tester.ensureVisible(find.text('Çıkış Yap'));
    await tester.tap(find.text('Çıkış Yap'));
    await tester.pumpAndSettle();
    expect(find.text('Yerel Mod'), findsOneWidget);
  });
}

Future<void> _switchMuscleView(
  WidgetTester tester,
  Finder diagram,
  String side,
) async {
  final selector = find.text(side);
  await tester.ensureVisible(selector);
  await tester.pumpAndSettle();
  await tester.tap(selector);
  await tester.pumpAndSettle();
  await tester.ensureVisible(diagram);
  await tester.pumpAndSettle();
}

Offset _musclePoint(Rect rect, Size size, {required Offset normalizedPoint}) {
  final figureHeight = size.height * 0.91;
  final figureWidth = math.min(size.width * 0.5, figureHeight * 0.62);
  final centerX = size.width / 2;
  return rect.topLeft +
      Offset(
        centerX - figureWidth / 2 + normalizedPoint.dx * figureWidth,
        size.height * 0.045 + normalizedPoint.dy * figureHeight,
      );
}
