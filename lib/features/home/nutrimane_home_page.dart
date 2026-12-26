import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import 'package:nutrimane/core/domain/entity/intake_entity.dart';
import 'package:nutrimane/core/domain/entity/intake_type_entity.dart';
import 'package:nutrimane/core/domain/entity/supplement_entity.dart';
import 'package:nutrimane/core/domain/entity/tracked_day_entity.dart';
import 'package:nutrimane/core/domain/usecase/add_intake_usecase.dart';
import 'package:nutrimane/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:nutrimane/core/presentation/widgets/home_folder.dart';
import 'package:nutrimane/core/presentation/widgets/nutrimane_art.dart';
import 'package:nutrimane/core/presentation/widgets/nutrimane_ui.dart';
import 'package:nutrimane/core/presentation/widgets/rolling_text.dart';
import 'package:nutrimane/core/styles/app_palette.dart';
import 'package:nutrimane/core/utils/locator.dart';
import 'package:nutrimane/core/utils/navigation_options.dart';
import 'package:nutrimane/features/add_meal/domain/entity/meal_entity.dart';
import 'package:nutrimane/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:nutrimane/features/add_meal/presentation/add_meal_screen.dart';
import 'package:nutrimane/features/add_meal/presentation/add_meal_type.dart';
import 'package:nutrimane/features/home/presentation/bloc/home_bloc.dart';
import 'package:nutrimane/generated/l10n.dart';

/// GymMane-style home page for NutriMane.
///
/// The page is deliberately a single scroll view: header, week strip, hero
/// card, search, recent shelf, folders, meal card, water/protein tiles and
/// supplements. Everything the user needs on a nutrition day sits on one
/// screen, in the same visual language as GymMane's nutrition page.
class NutrimaneHomePage extends StatefulWidget {
  const NutrimaneHomePage({super.key});

  @override
  State<NutrimaneHomePage> createState() => _NutrimaneHomePageState();
}

class _NutrimaneHomePageState extends State<NutrimaneHomePage>
    with WidgetsBindingObserver {
  late HomeBloc _homeBloc;
  AddMealType _meal = AddMealType.breakfastType;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _homeBloc = locator<HomeBloc>();
    _homeBloc.add(const LoadItemsEvent());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _homeBloc.add(const LoadItemsEvent());
    }
    super.didChangeAppLifecycleState(state);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      bloc: _homeBloc,
      builder: (context, state) {
        if (state is! HomeLoadedState) {
          return const Center(child: CircularProgressIndicator());
        }
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            children: [
              _header(context),
              const SizedBox(height: 16),
              _WeekStrip(),
              const SizedBox(height: 12),
              _HeroCard(state: state),
              const SizedBox(height: 12),
              _SearchBar(meal: _meal),
              const SizedBox(height: 14),
              _FoodShelf(state: state),
              const SizedBox(height: 6),
              _Folders(),
              const SizedBox(height: 22),
              _MealCard(
                meal: _meal,
                state: state,
                onMealChanged: (meal) => setState(() => _meal = meal),
              ),
              const SizedBox(height: 12),
              _WaterAndProteinTiles(state: state),
              const SizedBox(height: 12),
              _ProteinProfileCard(state: state),
              const SizedBox(height: 12),
              _SupplementsCard(state: state),
            ],
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final label = DateUtils.isSameDay(today, DateTime.now())
        ? S.of(context).homeLabel
        : DateUtils.isSameDay(yesterday, DateTime.now())
            ? 'Yesterday'
            : '${now.day}.${now.month}.${now.year}';
    return ScreenHeader(
      title: S.of(context).homeLabel,
      subtitle: label,
      actions: [
        RoundAction(
          label: S.of(context).settingsLabel,
          onTap: () => Navigator.of(context)
              .pushNamed(NavigationOptions.settingsRoute),
          child: Icon(
            PhosphorIconsBold.gearSix,
            size: 18,
            color: palette.textMuted,
          ),
        ),
      ],
    );
  }
}

class _WeekStrip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(const Duration(days: 6));
    return SizedBox(
      height: 62,
      child: FutureBuilder<List<TrackedDayEntity>>(
        future: locator<GetTrackedDayUsecase>()
            .getTrackedDaysByRange(start, today),
        builder: (context, snapshot) {
          final days = snapshot.data ?? const <TrackedDayEntity>[];
          final byDay = {
            for (final day in days)
              DateTime(day.day.year, day.day.month, day.day.day): day,
          };
          return Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: _DayDot(
                    day: start.add(Duration(days: i)),
                    tracked: byDay[start.add(Duration(days: i))],
                    palette: palette,
                    today: today,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.day,
    required this.tracked,
    required this.palette,
    required this.today,
  });

  final DateTime day;
  final TrackedDayEntity? tracked;
  final AppPalette palette;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final isToday = DateUtils.isSameDay(day, today);
    final goal = tracked?.calorieGoal ?? 0;
    final eaten = tracked?.caloriesTracked ?? 0;
    final pct = goal <= 0 ? 0.0 : (eaten / goal).clamp(0.0, 1.0);
    return Semantics(
      label: '${day.day}',
      child: Container(
        height: 52,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isToday ? palette.accent.withValues(alpha: 0.16) : Colors.transparent,
          border: Border.all(
            color: isToday ? palette.accent : palette.border,
            width: isToday ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isToday ? palette.accent : palette.textMuted,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: 22,
              height: 22,
              child: CalorieRing(
                pct: pct,
                size: 22,
                stroke: 3,
                color: palette.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.state});

  final HomeLoadedState state;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    final budget = state.totalKcalDaily;
    final left = budget - state.totalKcalSupplied;
    final macros = <(String, double, double, Color)>[
      (
        S.of(context).carbsLabel,
        state.totalCarbsIntake,
        state.totalCarbsGoal,
        palette.carbs
      ),
      (
        S.of(context).proteinLabel,
        state.totalProteinsIntake,
        state.totalProteinsGoal,
        palette.protein
      ),
      (
        S.of(context).fatLabel,
        state.totalFatsIntake,
        state.totalFatsGoal,
        palette.fat
      ),
    ];
    return SoftCard(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 18),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  icon: PhosphorIconsFill.forkKnife,
                  value: state.totalKcalSupplied.round(),
                  label: S.of(context).suppliedLabel,
                  color: palette.accent,
                ),
              ),
              CalorieRing(
                pct: budget <= 0 ? 0 : state.totalKcalSupplied / budget,
                size: 148,
                stroke: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      left >= 0
                          ? S.of(context).kcalLeftLabel
                          : S.of(context).kcalTooMuchLabel,
                      style: textTheme.bodySmall?.copyWith(
                        color: left >= 0 ? palette.textMuted : palette.fatColor,
                      ),
                    ),
                    RollingText(
                      '${left.abs().round()}',
                      style: textTheme.displaySmall!.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.textStrong,
                      ),
                    ),
                    Text(
                      '${state.totalKcalDaily.round()} kcal',
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _MiniStat(
                  icon: PhosphorIconsFill.fire,
                  value: state.totalKcalBurned.round(),
                  label: S.of(context).burnedLabel,
                  color: palette.carbs,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              for (final (label, value, goal, color) in macros) ...[
                if (label != macros.first.$1) const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    children: [
                      RollingText(
                        '${value.round()}',
                        style: textTheme.titleMedium!.copyWith(
                          fontWeight: FontWeight.w800,
                          color: palette.textStrong,
                        ),
                      ),
                      Text(
                        '/${goal.round()} g',
                        style: textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                      const SizedBox(height: 7),
                      MacroTrack(
                        pct: goal <= 0 ? 0 : value / goal,
                        color: color,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        label,
                        style: textTheme.labelMedium?.copyWith(
                          color: palette.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: RollingText(
            '$value',
            style: textTheme.titleLarge!.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.textStrong,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          style: textTheme.bodySmall?.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.meal});

  final AddMealType meal;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    return Row(
      children: [
        Expanded(
          child: Pressable(
            onTap: () => _openAddMeal(context),
            scale: 0.98,
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: palette.border),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsBold.magnifyingGlass,
                    size: 17,
                    color: palette.textMuted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      S.of(context).searchDefaultLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: palette.textMuted,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        RoundAction(
          label: S.of(context).scanProductLabel,
          size: 52,
          onTap: () => _openAddMeal(context),
          child: Icon(
            PhosphorIconsBold.barcode,
            size: 20,
            color: palette.textStrong,
          ),
        ),
      ],
    );
  }

  void _openAddMeal(BuildContext context) {
    Navigator.of(context).pushNamed(
      NavigationOptions.addMealRoute,
      arguments: AddMealScreenArguments(meal, DateTime.now()),
    );
  }
}

class _FoodShelf extends StatelessWidget {
  const _FoodShelf({required this.state});

  final HomeLoadedState state;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final recent = [
      ...state.breakfastIntakeList,
      ...state.lunchIntakeList,
      ...state.dinnerIntakeList,
      ...state.snackIntakeList,
    ]..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    if (recent.isEmpty) {
      return SoftCard(
        radius: 22,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            SizedBox(
              width: 112,
              height: 56,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (var i = 0; i < 3; i++)
                    Positioned(
                      left: i * 30.0,
                      child: FoodSticker(
                        name: 'Food $i',
                        size: 54,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                S.of(context).recentlyAddedLabel,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                    ),
              ),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: recent.take(8).length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final intake = recent[i];
          return _ShelfItem(intake: intake);
        },
      ),
    );
  }
}

class _ShelfItem extends StatelessWidget {
  const _ShelfItem({required this.intake});

  final IntakeEntity intake;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    return Pressable(
      onTap: () => Navigator.of(context).pushNamed(
        NavigationOptions.mealDetailRoute,
        arguments: intake,
      ),
      scale: 0.93,
      child: SizedBox(
        width: 80,
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(24),
              ),
              alignment: Alignment.center,
              child: FoodSticker(
                name: intake.meal.name ?? '?',
                imageUrl: intake.meal.thumbnailImageUrl,
                size: 62,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              intake.meal.name ?? '?',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.textMuted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Folders extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: HomeFolder(
            title: S.of(context).favouritesLabel,
            detail: S.of(context).recentlyAddedLabel,
            peek: StickerPeek(
              children: const [
                FoodSticker(name: 'Favourite', size: 54),
                FoodSticker(name: 'Favourite', size: 54),
                FoodSticker(name: 'Favourite', size: 54),
              ],
              fallbackIcon: PhosphorIconsFill.star,
            ),
            onTap: () => Navigator.of(context).pushNamed(
              NavigationOptions.addMealRoute,
              arguments: AddMealScreenArguments(
                AddMealType.breakfastType,
                DateTime.now(),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: HomeFolder(
            title: S.of(context).savedMealsLabel,
            detail: S.of(context).recentlyAddedLabel,
            peek: StickerPeek(
              children: const [
                FoodSticker(name: 'Saved', size: 54),
                FoodSticker(name: 'Saved', size: 54),
                FoodSticker(name: 'Saved', size: 54),
              ],
              fallbackIcon: PhosphorIconsFill.cookingPot,
            ),
            onTap: () => Navigator.of(context).pushNamed(
              NavigationOptions.addMealRoute,
              arguments: AddMealScreenArguments(
                AddMealType.lunchType,
                DateTime.now(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({
    required this.meal,
    required this.state,
    required this.onMealChanged,
  });

  final AddMealType meal;
  final HomeLoadedState state;
  final ValueChanged<AddMealType> onMealChanged;

  List<IntakeEntity> get intakes => switch (meal) {
        AddMealType.breakfastType => state.breakfastIntakeList,
        AddMealType.lunchType => state.lunchIntakeList,
        AddMealType.dinnerType => state.dinnerIntakeList,
        AddMealType.snackType => state.snackIntakeList,
      };

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    final meals = [
      (AddMealType.breakfastType, S.of(context).breakfastLabel),
      (AddMealType.lunchType, S.of(context).lunchLabel),
      (AddMealType.dinnerType, S.of(context).dinnerLabel),
      (AddMealType.snackType, S.of(context).snackLabel),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (type, label) in meals) ...[
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onMealChanged(type),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 180),
                    style: type == meal
                        ? textTheme.headlineSmall!.copyWith(
                            color: palette.textStrong,
                            fontWeight: FontWeight.w800,
                          )
                        : textTheme.titleMedium!.copyWith(
                            color: palette.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                    child: Text(label),
                  ),
                ),
                const SizedBox(width: 18),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        SoftCard(
          radius: 26,
          padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final intake in intakes)
                _MealEntryRow(intake: intake),
              if (intakes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    S.of(context).homeFirstMealHint,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              PrimaryButton(
                label: S.of(context).addLabel,
                icon: PhosphorIconsBold.plus,
                onTap: () => Navigator.of(context).pushNamed(
                  NavigationOptions.addMealRoute,
                  arguments: AddMealScreenArguments(meal, DateTime.now()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MealEntryRow extends StatelessWidget {
  const _MealEntryRow({required this.intake});

  final IntakeEntity intake;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          FoodSticker(
            name: intake.meal.name ?? '?',
            imageUrl: intake.meal.thumbnailImageUrl,
            size: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  intake.meal.name ?? '?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: palette.textStrong,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${intake.totalKcal.round()} kcal · '
                  '${intake.totalProteinsGram.round()} g protein',
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              PhosphorIconsBold.trash,
              size: 18,
              color: palette.textMuted,
            ),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

class _WaterAndProteinTiles extends StatelessWidget {
  const _WaterAndProteinTiles({required this.state});

  final HomeLoadedState state;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Tile(
              look: VesselLook.water,
              level: state.waterGoalMl <= 0
                  ? 0
                  : state.waterMlToday / state.waterGoalMl,
              title: S.of(context).waterLabel,
              value:
                  '${state.waterMlToday}/${state.waterGoalMl} ml',
              onTap: () => _showWaterSheet(context),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Tile(
              look: VesselLook.shake(palette.protein),
              level: state.totalProteinsGoal <= 0
                  ? 0
                  : state.totalProteinsIntake / state.totalProteinsGoal,
              title: S.of(context).proteinLabel,
              value:
                  '${state.totalProteinsIntake.round()}/${state.totalProteinsGoal.round()} g',
              onTap: () => _showProteinSheet(context),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showWaterSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => _WaterSheet(state: state),
    );
  }

  Future<void> _showProteinSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => _ProteinSheet(state: state),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.look,
    required this.level,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final VesselLook look;
  final double level;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    return SoftCard(
      radius: 26,
      padding: const EdgeInsets.all(14),
      child: Pressable(
        onTap: onTap,
        child: Column(
          children: [
            PhotoVessel(
              asset: look.asset,
              level: level,
              height: 90,
              liquid: look.liquid,
              top: look.top,
              bottom: look.bottom,
              curve: look.curve,
              texture: look.texture,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: textTheme.labelMedium?.copyWith(
                color: palette.textMuted,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            RollingText(
              value,
              style: textTheme.titleSmall!.copyWith(
                color: palette.textStrong,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _WaterSheet extends StatefulWidget {
  const _WaterSheet({required this.state});

  final HomeLoadedState state;

  @override
  State<_WaterSheet> createState() => _WaterSheetState();
}

class _WaterSheetState extends State<_WaterSheet> {
  double _amount = 250;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            S.of(context).logWaterDialogTitle,
            style: textTheme.headlineSmall?.copyWith(
              color: palette.textStrong,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          RollingText(
            '${_amount.round()} ml',
            style: textTheme.headlineMedium!.copyWith(
              color: palette.accent,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          Slider(
            value: _amount,
            min: 0,
            max: 1000,
            divisions: 20,
            label: '${_amount.round()} ml',
            onChanged: (value) => setState(() => _amount = value),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GhostButton(
                label: S.of(context).dialogCancelLabel,
                onTap: () => Navigator.of(context).pop(),
              ),
              PrimaryButton(
                label: S.of(context).addLabel,
                icon: PhosphorIconsBold.drop,
                onTap: _save,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final bloc = locator<HomeBloc>();
    await bloc.addWaterIntake(_amount.round());
    if (mounted) Navigator.of(context).pop();
  }
}

class _ProteinSheet extends StatefulWidget {
  const _ProteinSheet({required this.state});

  final HomeLoadedState state;

  @override
  State<_ProteinSheet> createState() => _ProteinSheetState();
}

class _ProteinSheetState extends State<_ProteinSheet> {
  double _protein = 30;
  final _nameController = TextEditingController(text: 'Protein shake');

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            S.of(context).proteinLabel,
            style: textTheme.headlineSmall?.copyWith(
              color: palette.textStrong,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: S.of(context).nameLabel,
              filled: true,
              fillColor: palette.surfaceMuted,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          RollingText(
            '${_protein.round()} g',
            style: textTheme.headlineMedium!.copyWith(
              color: palette.protein,
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          Slider(
            value: _protein,
            min: 0,
            max: 80,
            divisions: 16,
            label: '${_protein.round()} g',
            onChanged: (value) => setState(() => _protein = value),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GhostButton(
                label: S.of(context).dialogCancelLabel,
                onTap: () => Navigator.of(context).pop(),
              ),
              PrimaryButton(
                label: S.of(context).addLabel,
                icon: PhosphorIconsBold.plus,
                onTap: _save,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final protein = _protein;
    if (protein <= 0) return;
    final name = _nameController.text.trim();
    final meal = MealEntity(
      code: 'protein-shake',
      name: name.isEmpty ? 'Protein shake' : name,
      url: null,
      mealQuantity: '100',
      mealUnit: 'g',
      servingQuantity: 100,
      servingUnit: 'g',
      servingSize: '1 scoop',
      nutriments: MealNutrimentsEntity(
        energyKcal100: protein * 4,
        carbohydrates100: 0,
        fat100: 0,
        proteins100: protein,
        sugars100: 0,
        saturatedFat100: 0,
        fiber100: 0,
      ),
      source: MealSourceEntity.custom,
    );
    final intake = IntakeEntity(
      id: 'protein-${DateTime.now().millisecondsSinceEpoch}',
      unit: 'g',
      amount: 100,
      type: IntakeTypeEntity.snack,
      meal: meal,
      dateTime: DateTime.now(),
    );
    await locator<AddIntakeUsecase>().addIntake(intake);
    locator<HomeBloc>().add(const LoadItemsEvent());
    if (mounted) Navigator.of(context).pop();
  }
}

class _ProteinProfileCard extends StatelessWidget {
  const _ProteinProfileCard({required this.state});

  final HomeLoadedState state;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    final weight = state.userWeightKg > 0 ? state.userWeightKg : 1;
    final perKg = state.totalProteinsIntake / weight;
    final pct = state.totalProteinsGoal <= 0
        ? 0.0
        : (state.totalProteinsIntake / state.totalProteinsGoal).clamp(0.0, 1.0);
    final quality = perKg >= 1.6
        ? 'High'
        : perKg >= 1.2
            ? 'Good'
            : perKg >= 0.8
                ? 'Fair'
                : 'Low';
    final qualityColor = perKg >= 1.6
        ? palette.protein
        : perKg >= 1.2
            ? palette.carbs
            : perKg >= 0.8
                ? palette.fat
                : palette.textMuted;
    return SoftCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsFill.dna,
                size: 14,
                color: palette.protein,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: SectionLabel(S.of(context).proteinLabel),
              ),
              Pill(label: quality, color: qualityColor),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RollingText(
                      perKg.toStringAsFixed(1),
                      style: textTheme.headlineSmall!.copyWith(
                        color: palette.textStrong,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'g / kg body weight',
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    RollingText(
                      '${state.totalProteinsIntake.round()}',
                      style: textTheme.headlineSmall!.copyWith(
                        color: palette.textStrong,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '/ ${state.totalProteinsGoal.round()} g',
                      style: textTheme.bodySmall?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          MacroTrack(pct: pct, color: palette.protein, height: 8),
        ],
      ),
    );
  }
}

class _SupplementsCard extends StatelessWidget {
  const _SupplementsCard({required this.state});

  final HomeLoadedState state;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    final repository = locator<SupplementRepository>();
    return ListenableBuilder(
      listenable: repository,
      builder: (context, _) {
        final supplements = repository.supplements;
        final today = DateTime.now();
        final due = supplements.where((s) => !s.takenOn(today)).length;
        return SoftCard(
          radius: 26,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    PhosphorIconsFill.pill,
                    size: 14,
                    color: palette.accent,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: SectionLabel(S.of(context).supplementsLabel),
                  ),
                  if (due > 0)
                    Pill(
                      label: S.of(context).supplementDueLabel(due),
                      color: palette.accent,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              for (final supplement in supplements)
                _SupplementRow(supplement: supplement),
              if (supplements.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No supplements yet',
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              GhostButton(
                label: S.of(context).addLabel,
                icon: PhosphorIconsBold.plus,
                onTap: () => _showSupplementSheet(context),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showSupplementSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const _SupplementSheet(),
    );
  }
}

class _SupplementRow extends StatelessWidget {
  const _SupplementRow({required this.supplement});

  final SupplementEntity supplement;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    final repository = locator<SupplementRepository>();
    final taken = supplement.takenOn(DateTime.now());
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              taken
                  ? PhosphorIconsFill.checkCircle
                  : PhosphorIconsBold.circle,
              size: 22,
              color: taken ? palette.accent : palette.textMuted,
            ),
            onPressed: () =>
                repository.toggleTaken(supplement, DateTime.now()),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  supplement.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: taken ? palette.textMuted : palette.textStrong,
                    fontWeight: FontWeight.w700,
                    decoration: taken ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  '${supplement.dose} ${supplement.unit} · ${supplement.timeOfDay}',
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              PhosphorIconsBold.trash,
              size: 18,
              color: palette.textMuted,
            ),
            onPressed: () => repository.delete(supplement.id),
          ),
        ],
      ),
    );
  }
}

class _SupplementSheet extends StatefulWidget {
  const _SupplementSheet();

  @override
  State<_SupplementSheet> createState() => _SupplementSheetState();
}

class _SupplementSheetState extends State<_SupplementSheet> {
  final _nameController = TextEditingController();
  final _doseController = TextEditingController(text: '1');
  String _unit = 'pill';
  String _timeOfDay = 'morning';

  @override
  void dispose() {
    _nameController.dispose();
    _doseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.paddingOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            S.of(context).supplementsLabel,
            style: textTheme.headlineSmall?.copyWith(
              color: palette.textStrong,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Name',
              filled: true,
              fillColor: palette.surfaceMuted,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _doseController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Dose',
                    filled: true,
                    fillColor: palette.surfaceMuted,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: _unit,
                items: const [
                  DropdownMenuItem(value: 'pill', child: Text('pill')),
                  DropdownMenuItem(value: 'g', child: Text('g')),
                  DropdownMenuItem(value: 'ml', child: Text('ml')),
                  DropdownMenuItem(value: 'IU', child: Text('IU')),
                ],
                onChanged: (value) =>
                    setState(() => _unit = value ?? 'pill'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButton<String>(
            value: _timeOfDay,
            isExpanded: true,
            items: const [
              DropdownMenuItem(value: 'morning', child: Text('Morning')),
              DropdownMenuItem(value: 'noon', child: Text('Noon')),
              DropdownMenuItem(value: 'evening', child: Text('Evening')),
              DropdownMenuItem(value: 'night', child: Text('Night')),
            ],
            onChanged: (value) =>
                setState(() => _timeOfDay = value ?? 'morning'),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: S.of(context).addLabel,
            icon: PhosphorIconsBold.plus,
            onTap: _save,
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final dose = double.tryParse(_doseController.text.trim()) ?? 1;
    if (name.isEmpty) return;
    final repository = locator<SupplementRepository>();
    await repository.add(
      SupplementEntity.empty().copyWith(
        name: name,
        dose: dose,
        unit: _unit,
        timeOfDay: _timeOfDay,
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }
}
