// Generates real screenshots of the NutriMane home page by pumping the
// actual widget tree with the app's own theme and fonts.
//
// Run with:
//   flutter test --update-goldens test/screenshots_test.dart
//
// The PNGs land in test/goldens/. These are not device captures — they are
// the real UI rendered by the real widgets, driven from a scripted state.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:nutrimane/core/domain/entity/body_weight_unit_entity.dart';
import 'package:nutrimane/core/domain/entity/intake_entity.dart';
import 'package:nutrimane/core/domain/entity/intake_type_entity.dart';
import 'package:nutrimane/core/domain/entity/supplement_entity.dart';
import 'package:nutrimane/core/domain/entity/tracked_day_entity.dart';
import 'package:nutrimane/core/domain/entity/user_gender_entity.dart';
import 'package:nutrimane/core/domain/entity/water_intake_entity.dart';
import 'package:nutrimane/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:nutrimane/core/styles/app_palette.dart';
import 'package:nutrimane/core/styles/app_theme.dart';
import 'package:nutrimane/core/utils/locator.dart';
import 'package:nutrimane/features/add_meal/domain/entity/meal_entity.dart';
import 'package:nutrimane/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:nutrimane/features/home/nutrimane_home_page.dart';
import 'package:nutrimane/features/home/presentation/bloc/home_bloc.dart';
import 'package:nutrimane/generated/l10n.dart';

import 'helpers/fake_hive_db_provider.dart';

/// Project root, so font files resolve regardless of the test CWD.
final _root = Directory.current.path;

Future<void> _loadFonts() async {
  Future<ByteData> bytesOf(String path) async {
    final data = await File(path).readAsBytes();
    return ByteData.view(data.buffer, data.offsetInBytes, data.length);
  }

  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(bytesOf(path));
    }
    await loader.load();
  }

  const sdkFonts = '/home/z/my-project/tools/flutter/bin/cache/artifacts'
      '/material_fonts';
  const phosphor = '/home/z/.pub-cache/hosted/pub.dev/'
      'phosphoricons_flutter-1.1.1/lib/fonts';

  // Real fonts, so goldens show text and icons instead of blocks.
  await load('Roboto', [
    '$sdkFonts/Roboto-Regular.ttf',
    '$sdkFonts/Roboto-Bold.ttf',
    '$sdkFonts/Roboto-Medium.ttf',
    '$sdkFonts/Roboto-Light.ttf',
    '$sdkFonts/Roboto-Black.ttf',
  ]);
  await load('MaterialIcons', ['$sdkFonts/MaterialIcons-Regular.otf']);
  await load('Nunito', ['$_root/fonts/Nunito.ttf']);
  await load('Poppins', [
    '$_root/fonts/Poppins-Regular.ttf',
    '$_root/fonts/Poppins-Medium.ttf',
    '$_root/fonts/Poppins-SemiBold.ttf',
    '$_root/fonts/Poppins-Bold.ttf',
    '$_root/fonts/Poppins-ExtraBold.ttf',
    '$_root/fonts/Poppins-Black.ttf',
  ]);
  await load('CustomIcons', ['$_root/fonts/CustomIcons.ttf']);
  // IconData from a package resolves its family as
  // 'packages/<package>/<family>', so each Phosphor style must be
  // registered under that prefixed name (plus the plain name for any
  // direct TextStyle uses).
  await load('PhosphorRegular', ['$phosphor/Phosphor.ttf']);
  await load('PhosphorBold', ['$phosphor/Phosphor-Bold.ttf']);
  await load('PhosphorFill', ['$phosphor/Phosphor-Fill.ttf']);
  await load('packages/phosphoricons_flutter/PhosphorRegular',
      ['$phosphor/Phosphor.ttf']);
  await load('packages/phosphoricons_flutter/PhosphorBold',
      ['$phosphor/Phosphor-Bold.ttf']);
  await load('packages/phosphoricons_flutter/PhosphorFill',
      ['$phosphor/Phosphor-Fill.ttf']);
}

class _DemoHomeBloc extends Fake implements HomeBloc {
  _DemoHomeBloc(this._state);

  final HomeState _state;

  @override
  HomeState get state => _state;

  @override
  Stream<HomeState> get stream => const Stream.empty();

  @override
  void add(HomeEvent event) {}

  @override
  bool get isClosed => false;
}

class _DemoTrackedDayUsecase extends Fake implements GetTrackedDayUsecase {
  _DemoTrackedDayUsecase(this._days);

  final List<TrackedDayEntity> _days;

  @override
  Future<List<TrackedDayEntity>> getTrackedDaysByRange(
    DateTime start,
    DateTime end,
  ) async => _days;
}

/// DB provider that only answers the supplement box, which is all the
/// home page touches through SupplementRepository.
class _SupplementDb extends FakeHiveDBProvider {
  _SupplementDb(this._supplements);

  final Box<String> _supplements;

  @override
  Box<String> get supplementBox => _supplements;
}

MealEntity _food(
  String name,
  String brand, {
  double kcal100 = 150,
  double carbs100 = 20,
  double fat100 = 4,
  double protein100 = 8,
  double sugars100 = 3,
  double satFat100 = 1,
  double fiber100 = 2,
}) {
  return MealEntity(
    code: null,
    name: name,
    brands: brand,
    url: 'https://world.openfoodfacts.org',
    mealQuantity: '100',
    mealUnit: 'g',
    servingQuantity: null,
    servingUnit: null,
    servingSize: null,
    nutriments: MealNutrimentsEntity(
      energyKcal100: kcal100,
      carbohydrates100: carbs100,
      fat100: fat100,
      proteins100: protein100,
      sugars100: sugars100,
      saturatedFat100: satFat100,
      fiber100: fiber100,
    ),
    source: MealSourceEntity.off,
  );
}

IntakeEntity _intake(String id, MealEntity meal, double amount, IntakeTypeEntity type) {
  return IntakeEntity(
    id: id,
    unit: 'g',
    amount: amount,
    type: type,
    meal: meal,
    dateTime: DateTime.now().subtract(const Duration(hours: 3)),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  // Real file I/O (opening Hive boxes) must live outside testWidgets'
  // fake-async zone, so the supplement box is opened here and shared.
  late Box<String> supplementBox;
  setUp(() async {
    final tempDir = await Directory.systemTemp.createTemp('nutrimane_golden');
    Hive.init(tempDir.path);
    supplementBox = await Hive.openBox<String>('SupplementBox');

    final today = DateTime.now();
    final todayKey =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    await supplementBox.putAll({
      's1': jsonEncode(SupplementEntity(
        id: 's1',
        name: 'Creatine Monohydrate',
        dose: 5,
        unit: 'g',
        timeOfDay: 'morning',
        takenDays: {todayKey},
      ).toJson()),
      's2': jsonEncode(SupplementEntity(
        id: 's2',
        name: 'Vitamin D3 + K2',
        dose: 1000,
        unit: 'IU',
        timeOfDay: 'morning',
        takenDays: {todayKey},
      ).toJson()),
      's3': jsonEncode(SupplementEntity(
        id: 's3',
        name: 'Omega-3 Fish Oil',
        dose: 1000,
        unit: 'mg',
        timeOfDay: 'evening',
        takenDays: {},
      ).toJson()),
    });
  });

  tearDown(() async {
    await Hive.close();
  });

  testWidgets(
    'home page screenshots',
    (tester) async {

    final now = DateTime.now();
    final days = <TrackedDayEntity>[
      for (var i = 6; i >= 0; i--)
        TrackedDayEntity(
          day: DateTime(now.year, now.month, now.day - i),
          calorieGoal: 2400,
          caloriesTracked: 1400 + i * 120.0,
        ),
    ];

    final oats = _food(
      'Whole Grain Oats',
      'Quaker',
      kcal100: 389,
      carbs100: 66,
      fat100: 7,
      protein100: 17,
      fiber100: 10,
    );
    final berries = _food(
      'Blueberries',
      'Fresh',
      kcal100: 57,
      carbs100: 14,
      fat100: 0.3,
      protein100: 0.7,
    );
    final chickenBowl = _food(
      'Chicken & Rice Bowl',
      'Homemade',
      kcal100: 148,
      carbs100: 18,
      fat100: 3,
      protein100: 12,
    );
    final yogurt = _food(
      'Greek Yogurt 2%',
      'Fage',
      kcal100: 73,
      carbs100: 4,
      fat100: 2,
      protein100: 10,
    );

    final state = HomeLoadedState(
      showDisclaimerDialog: false,
      totalKcalDaily: 2400,
      totalKcalLeft: 1280,
      totalKcalSupplied: 1120,
      totalKcalBurned: 320,
      totalCarbsIntake: 96,
      totalFatsIntake: 34,
      totalProteinsIntake: 78,
      totalCarbsGoal: 240,
      totalFatsGoal: 70,
      totalProteinsGoal: 150,
      userActivityList: const [],
      breakfastIntakeList: [
        _intake('i1', oats, 80, IntakeTypeEntity.breakfast),
        _intake('i2', berries, 60, IntakeTypeEntity.breakfast),
      ],
      lunchIntakeList: [
        _intake('i3', chickenBowl, 350, IntakeTypeEntity.lunch),
      ],
      dinnerIntakeList: const [],
      snackIntakeList: [
        _intake('i4', yogurt, 150, IntakeTypeEntity.snack),
      ],
      usesImperialUnits: false,
      bodyWeightUnit: BodyWeightUnit.kg,
      userWeightKg: 78,
      breakfastKcalTarget: 720,
      lunchKcalTarget: 960,
      dinnerKcalTarget: 480,
      snackKcalTarget: 240,
      breakfastSharePct: 30,
      lunchSharePct: 40,
      dinnerSharePct: 20,
      snackSharePct: 10,
      userGender: UserGenderEntity.male,
      userCaloriesProfile: null,
      waterMlToday: 1250,
      waterGoalMl: 3000,
      waterIntakes: [
        WaterIntakeEntity(
          id: 'w1',
          dateTime: now.subtract(const Duration(hours: 2)),
          amountMl: 500,
        ),
        WaterIntakeEntity(
          id: 'w2',
          dateTime: now.subtract(const Duration(minutes: 30)),
          amountMl: 250,
        ),
      ],
    );

    locator
      ..registerSingleton<HomeBloc>(_DemoHomeBloc(state))
      ..registerSingleton<GetTrackedDayUsecase>(_DemoTrackedDayUsecase(days))
      ..registerSingleton<SupplementRepository>(
        SupplementRepository(_SupplementDb(supplementBox)),
      );

    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(locator.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(AppPalette.light),
        darkTheme: buildAppTheme(AppPalette.dark),
        themeMode: ThemeMode.dark,
        locale: const Locale('en'),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.supportedLocales,
        home: const NutrimaneHomePage(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_top.png'),
    );

    // Scroll down to the water, protein and supplements cards.
    await tester.drag(
      find.byType(NutrimaneHomePage),
      const Offset(0, -620),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/home_bottom.png'),
    );

    // Dispose the tree so the looping tile animations release their timers
    // and the test can finish instead of waiting on them forever.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
