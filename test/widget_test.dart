Warning: truncated output (original token count: 103264)
Total output lines: 12435

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:life_shuffle/main.dart';
import 'package:life_shuffle/models/activity.dart';
import 'package:life_shuffle/models/day_plan.dart';
import 'package:life_shuffle/models/event_suggestion.dart';
import 'package:life_shuffle/models/manual_plan_item.dart';
import 'package:life_shuffle/models/mock_data.dart';
import 'package:life_shuffle/models/plan_history_entry.dart';
import 'package:life_shuffle/models/progress_summary.dart';
import 'package:life_shuffle/models/range_type.dart';
import 'package:life_shuffle/models/user_event_source.dart';
import 'package:life_shuffle/screens/activities_screen.dart';
import 'package:life_shuffle/screens/calendar_name_screen.dart';
import 'package:life_shuffle/screens/check_in_catchup_screen.dart';
import 'package:life_shuffle/screens/check_in_one_by_one_screen.dart';
import 'package:life_shuffle/screens/display_name_screen.dart';
import 'package:life_shuffle/screens/history_screen.dart';
import 'package:life_shuffle/screens/onboarding_screen.dart';
import 'package:life_shuffle/screens/outside_events_screen.dart';
import 'package:life_shuffle/screens/plan_screen.dart';
import 'package:life_shuffle/screens/print_preview_screen.dart';
import 'package:life_shuffle/screens/progress_screen.dart';
import 'package:life_shuffle/screens/settings_screen.dart';
import 'package:life_shuffle/screens/today_screen.dart';
import 'package:life_shuffle/screens/week_review_screen.dart';
import 'package:life_shuffle/state/app_state.dart';
import 'package:life_shuffle/services/firestore_sync_service.dart';
import 'package:life_shuffle/services/persistence_service.dart';
import 'package:life_shuffle/services/planner_service.dart';
import 'package:life_shuffle/services/range_planner_service.dart';
import 'package:life_shuffle/services/starter_activity_library.dart';
import 'package:life_shuffle/services/text_week_export_service.dart';
import 'package:life_shuffle/theme/app_colors.dart';
import 'package:life_shuffle/widgets/auth_gate.dart';
import 'package:life_shuffle/widgets/bottom_nav_shell.dart';
import 'package:life_shuffle/widgets/check_in_circle.dart';
import 'package:life_shuffle/widgets/life_shuffle_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    final appState = AppState(activities: PlannerService.defaultActivities);
    await tester.pumpWidget(LifeShuffleApp(appState: appState));
    expect(find.byType(LifeShuffleApp), findsOneWidget);
  });

  testWidgets('Display name confirmation uses provided default name',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DisplayNameScreen(
          initialName: 'Kwame Google',
          onConfirm: (_) => true,
        ),
      ),
    );

    expect(find.text('Confirm your name'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Kwame Google'), findsOneWidget);
  });

  testWidgets('Display name confirmation allows editing a non-empty name',
      (WidgetTester tester) async {
    String? savedName;
    await tester.pumpWidget(
      MaterialApp(
        home: DisplayNameScreen(
          initialName: 'Kwame Google',
          onConfirm: (displayName) {
            savedName = displayName.trim();
            return savedName!.isNotEmpty;
          },
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '  Kwame O  ');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(savedName, 'Kwame O');
  });

  test('AppState confirms, validates, and persists display name', () async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);

    expect(appState.displayNameConfirmed, isFalse);
    expect(appState.confirmDisplayName('   '), isFalse);
    expect(appState.displayNameConfirmed, isFalse);

    expect(appState.confirmDisplayName('  Kwame   O  '), isTrue);
    expect(appState.displayName, 'Kwame O');
    expect(appState.displayNameConfirmed, isTrue);

    final saved = PersistenceService.load(PlannerService.defaultActivities);
    expect(saved.displayName, 'Kwame O');
    expect(saved.displayNameConfirmed, isTrue);
  });

  testWidgets('Calendar name prompt uses provided default name',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarNameScreen(
          initialName: 'Kwame and Laura',
          onConfirm: (_) => true,
        ),
      ),
    );

    expect(find.text('Name your first calendar'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Kwame and Laura'), findsOneWidget);
  });

  testWidgets('Calendar name prompt allows editing a non-empty name',
      (WidgetTester tester) async {
    String? savedName;
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarNameScreen(
          initialName: 'Kwame and Laura',
          onConfirm: (calendarName) {
            savedName = calendarName.trim();
            return savedName!.isNotEmpty;
          },
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '  Weekend ideas  ');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(savedName, 'Weekend ideas');
  });

  test('AppState confirms, validates, and persists calendar name', () async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);

    expect(appState.calendarNameConfirmed, isFalse);
    expect(appState.confirmCalendarTitle('   '), isFalse);
    expect(appState.calendarNameConfirmed, isFalse);

    expect(appState.confirmCalendarTitle('  Weekend   ideas  '), isTrue);
    expect(appState.calendarTitle, 'Weekend ideas');
    expect(appState.calendarNameConfirmed, isTrue);

    final saved = PersistenceService.load(PlannerService.defaultActivities);
    expect(saved.calendarTitle, 'Weekend ideas');
    expect(saved.calendarNameConfirmed, isTrue);
  });

  test('AppState rename syncs calendar title without changing feed token',
      () async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final renamedSync = Completer<SavedState>();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadDefaultCalendar: (_) async => null,
      saveFirestoreState: (_, state) async {
        if (state.calendarTitle == 'Renamed calendar' &&
            !renamedSync.isCompleted) {
          renamedSync.complete(state);
        }
        return FirestoreSyncResult.success();
      },
    );

    appState.setFeedEnabled(true);
    final originalToken = appState.feedToken;
    expect(originalToken, isNotNull);

    appState.setUserId('rename_user');
    expect(appState.renameCalendarTitle('  Renamed   calendar  '), isTrue);

    final syncedState = await renamedSync.future.timeout(
      const Duration(seconds: 1),
    );
    final saved = PersistenceService.load(PlannerService.defaultActivities);

    expect(appState.calendarTitle, 'Renamed calendar');
    expect(appState.feedToken, originalToken);
    expect(appState.feedEnabled, isTrue);
    expect(syncedState.calendarTitle, 'Renamed calendar');
    expect(syncedState.feedToken, originalToken);
    expect(saved.calendarTitle, 'Renamed calendar');
    expect(saved.feedToken, originalToken);
  });

  test('AppState completes and persists intro onboarding', () async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);

    expect(appState.introOnboardingCompleted, isFalse);

    appState.completeIntroOnboarding();

    expect(appState.introOnboardingCompleted, isTrue);
    final saved = PersistenceService.load(PlannerService.defaultActivities);
    expect(saved.introOnboardingCompleted, isTrue);

    final restored = AppState(
      activities: saved.activities,
      savedState: saved,
    );
    expect(restored.introOnboardingCompleted, isTrue);
  });

  test('SavedState maps intro onboarding completion for Firestore sync', () {
    const state = SavedState(
      activities: [],
      seed: 0,
      updatedAtMillis: 100,
      introOnboardingCompleted: true,
      enabledMap: {},
      checkinMap: {},
      lockedMap: {},
    );

    final map = state.toMap();
    expect(map['introOnboardingCompleted'], isTrue);

    final restored = SavedState.fromMap(map);
    expect(restored.introOnboardingCompleted, isTrue);

    final defaulted = SavedState.fromMap(const {});
    expect(defaulted.introOnboardingCompleted, isFalse);
  });

  test('SavedState defaults missing rangeType to week and round-trips it', () {
    final defaulted = SavedState.fromMap(const {});
    expect(defaulted.rangeType, RangeType.week);

    const state = SavedState(
      activities: [],
      seed: 0,
      updatedAtMillis: 100,
      rangeType: RangeType.week,
      enabledMap: {},
      checkinMap: {},
      lockedMap: {},
    );
    final map = state.toMap();
    expect(map['rangeType'], 'week');

    final restored = SavedState.fromMap(map);
    expect(restored.rangeType, RangeType.week);

    final fromUnknownValue = SavedState.fromMap({
      ...map,
      'rangeType': 'someFutureRangeNotYetSupported',
    });
    expect(fromUnknownValue.rangeType, RangeType.week);
  });

  test(
      'SavedState defaults a missing viewMode to rangeType, and round-trips '
      'an explicit one', () {
    const defaultedToWeek = SavedState(
      activities: [],
      seed: 0,
      updatedAtMillis: 100,
      rangeType: RangeType.week,
      enabledMap: {},
      checkinMap: {},
      lockedMap: {},
    );
    expect(defaultedToWeek.viewMode, RangeType.week);

    const defaultedToMonth = SavedState(
      activities: [],
      seed: 0,
      updatedAtMillis: 100,
      rangeType: RangeType.month,
      enabledMap: {},
      checkinMap: {},
      lockedMap: {},
    );
    // No explicit viewMode given: defaults to whatever was generated, not
    // hardcoded to week, so old saves (from before view/horizon were
    // separated) keep showing what they always showed.
    expect(defaultedToMonth.viewMode, RangeType.month);

    const explicit = SavedState(
      activities: [],
      seed: 0,
      updatedAtMillis: 100,
      rangeType: RangeType.month,
      viewMode: RangeType.week,
      enabledMap: {},
      checkinMap: {},
      lockedMap: {},
    );
    final map = explicit.toMap();
    expect(map['viewMode'], 'week');
    final restored = SavedState.fromMap(map);
    expect(restored.viewMode, RangeType.week);
    expect(restored.rangeType, RangeType.month);
  });

  test('SavedState round-trips rangeStart and defaults it to null', () {
    final defaulted = SavedState.fromMap(const {});
    expect(defaulted.rangeStart, isNull);

    final start = DateTime(2026, 6, 22);
    final state = SavedState(
      activities: const [],
      seed: 0,
      updatedAtMillis: 100,
      rangeStart: start,
      enabledMap: const {},
      checkinMap: const {},
      lockedMap: const {},
    );
    final map = state.toMap();
    expect(map['rangeStartMillis'], start.millisecondsSinceEpoch);

    final restored = SavedState.fromMap(map);
    expect(restored.rangeStart, start);
  });

  testWidgets(
      'Fresh user flow asks display name, calendar name, onboarding, then app',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);

    await tester.pumpWidget(
      MaterialApp(home: AuthGate(appState: appState)),
    );

    expect(find.byType(DisplayNameScreen), findsOneWidget);
    expect(find.byType(CalendarNameScreen), findsNothing);

    await tester.enterText(find.byType(TextField), 'Kwame');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.byType(DisplayNameScreen), findsNothing);
    expect(find.byType(CalendarNameScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Kwame and Laura');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.byType(CalendarNameScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);

    await _completeOnboarding(tester);

    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(BottomNavShell), findsOneWidget);
    expect(appState.introOnboardingCompleted, isTrue);
    final saved = PersistenceService.load(PlannerService.defaultActivities);
    expect(saved.introOnboardingCompleted, isTrue);
  });

  testWidgets('Onboarding shows planning-dimensions step with toggles',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: OnboardingScreen(onComplete: () {}),
        ),
      ),
    );

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Choose planning\ndetails'), findsOneWidget);
    expect(find.text('Difficulty'), findsOneWidget);
    expect(find.text('Energy'), findsOneWidget);
    expect(find.text('Social'), findsOneWidget);
    expect(
      find.text('Helps avoid stacking too many hard activities.'),
      findsOneWidget,
    );
    expect(
      find.text('Helps match activities to low, medium, or high energy days.'),
      findsOneWidget,
    );
    expect(
      find.text('Helps mark activities as solo, together, group, or either.'),
      findsOneWidget,
    );
    expect(find.byType(Switch), findsNWidgets(3));
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets(
      'Toggling dimensions during onboarding updates AppState and persists',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: OnboardingScreen(onComplete: () {}),
        ),
      ),
    );

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }

    expect(appState.difficultyEnabled, isFalse);
    expect(appState.energyEnabled, isFalse);
    expect(appState.socialEnabled, isFalse);

    final switches = find.byType(Switch);
    await tester.tap(switches.at(0));
    await tester.pump();
    await tester.tap(switches.at(1));
    await tester.pump();
    await tester.tap(switches.at(2));
    await tester.pump();

    expect(appState.difficultyEnabled, isTrue);
    expect(appState.energyEnabled, isTrue);
    expect(appState.socialEnabled, isTrue);

    final saved = PersistenceService.load(PlannerService.defaultActivities);
    expect(saved.difficultyEnabled, isTrue);
    expect(saved.energyEnabled, isTrue);
    expect(saved.socialEnabled, isTrue);
  });

  testWidgets(
      'Completing onboarding persists chosen dimension settings alongside completion',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);

    await tester.pumpWidget(
      MaterialApp(home: AuthGate(appState: appState)),
    );

    await tester.enterText(find.byType(TextField), 'Kwame');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Kwame and Laura');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.byType(OnboardingScreen), findsOneWidget);

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byType(Switch).first);
    await tester.pump();

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomNavShell), findsOneWidget);
    expect(appState.introOnboardingCompleted, isTrue);
    expect(appState.difficultyEnabled, isTrue);

    final saved = PersistenceService.load(PlannerService.defaultActivities);
    expect(saved.introOnboardingCompleted, isTrue);
    expect(saved.difficultyEnabled, isTrue);
  });

  testWidgets('Returning local user skips mini onboarding when completed',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      savedState: const SavedState(
        activities: [],
        seed: 0,
        updatedAtMillis: 1000,
        displayName: 'Kwame',
        displayNameConfirmed: true,
        calendarTitle: 'Kwame and Laura',
        calendarNameConfirmed: true,
        introOnboardingCompleted: true,
        enabledMap: {},
        checkinMap: {},
        lockedMap: {},
      ),
    );

    await tester.pumpWidget(
      MaterialApp(home: AuthGate(appState: appState)),
    );
    await tester.pump();

    expect(find.byType(DisplayNameScreen), findsNothing);
    expect(find.byType(CalendarNameScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(BottomNavShell), findsOneWidget);
  });

  testWidgets('Returning remote user skips both name screens',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final remoteLoad = Completer<FirestoreCalendar?>();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadDefaultCalendar: (_) => remoteLoad.future,
      saveFirestoreState: (_, __) async => FirestoreSyncResult.success(),
    );

    appState.setUserId('returning_user');
    await tester.pumpWidget(
      MaterialApp(home: AuthGate(appState: appState)),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(DisplayNameScreen), findsNothing);
    expect(find.byType(CalendarNameScreen), findsNothing);

    remoteLoad.complete(
      _remoteCalendar(
        userId: 'returning_user',
        displayNameConfirmed: true,
        calendarNameConfirmed: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DisplayNameScreen), findsNothing);
    expect(find.byType(CalendarNameScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets(
      'Cleared local data with remote intro completed skips mini onboarding',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final remoteLoad = Completer<FirestoreCalendar?>();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadDefaultCalendar: (_) => remoteLoad.future,
      saveFirestoreState: (_, __) async => FirestoreSyncResult.success(),
    );

    appState.setUserId('remote_intro_completed_user');
    await tester.pumpWidget(
      MaterialApp(home: AuthGate(appState: appState)),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);

    remoteLoad.complete(
      _remoteCalendar(
        userId: 'remote_intro_completed_user',
        displayNameConfirmed: true,
        calendarNameConfirmed: true,
        introOnboardingCompleted: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(appState.introOnboardingCompleted, isTrue);
    expect(find.byType(DisplayNameScreen), findsNothing);
    expect(find.byType(CalendarNameScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(BottomNavShell), findsOneWidget);
  });

  testWidgets(
      'Partial remote state with only calendar confirmed asks display name only',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final remoteLoad = Completer<FirestoreCalendar?>();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadDefaultCalendar: (_) => remoteLoad.future,
      saveFirestoreState: (_, __) async => FirestoreSyncResult.success(),
    );

    appState.setUserId('partial_display_user');
    await tester.pumpWidget(
      MaterialApp(home: AuthGate(appState: appState)),
    );

    remoteLoad.complete(
      _remoteCalendar(
        userId: 'partial_display_user',
        displayNameConfirmed: false,
        calendarNameConfirmed: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DisplayNameScreen), findsOneWidget);
    expect(find.byType(CalendarNameScreen), findsNothing);

    await tester.enterText(find.byType(TextField), 'Kwame');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.byType(DisplayNameScreen), findsNothing);
    expect(find.byType(CalendarNameScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets(
      'Partial remote state with only display confirmed asks calendar name only',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final remoteLoad = Completer<FirestoreCalendar?>();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadDefaultCalendar: (_) => remoteLoad.future,
      saveFirestoreState: (_, __) async => FirestoreSyncResult.success(),
    );

    appState.setUserId('partial_calendar_user');
    await tester.pumpWidget(
      MaterialApp(home: AuthGate(appState: appState)),
    );

    remoteLoad.complete(
      _remoteCalendar(
        userId: 'partial_calendar_user',
        displayNameConfirmed: true,
        calendarNameConfirmed: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(DisplayNameScreen), findsNothing);
    expect(find.byType(CalendarNameScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Kwame and Laura');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.byType(DisplayNameScreen), findsNothing);
    expect(find.byType(CalendarNameScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('Delayed remote sync updates AuthGate routing after app boot',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final remoteLoad = Completer<FirestoreCalendar?>();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadDefaultCalendar: (_) => remoteLoad.future,
      saveFirestoreState: (_, __) async => FirestoreSyncResult.success(),
    );

    appState.setUserId('delayed_sync_user');
    await tester.pumpWidget(
      MaterialApp(home: AuthGate(appState: appState)),
    );
    await tester.pump();

    expect(appState.isSyncingInitialState, isTrue);
    expect(appState.isInitialSyncComplete, isFalse);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(DisplayNameScreen), findsNothing);

    remoteLoad.complete(
      _remoteCalendar(
        userId: 'delayed_sync_user',
        displayNameConfirmed: true,
        calendarNameConfirmed: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(appState.isSyncingInitialState, isFalse);
    expect(appState.isInitialSyncComplete, isTrue);
    expect(find.byType(DisplayNameScreen), findsNothing);
    expect(find.byType(CalendarNameScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('Settings displays confirmed display name',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);
    appState.confirmDisplayName('Laura');

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );

    expect(find.text('Laura'), findsOneWidget);
    expect(find.text('Local-only mode'), findsNothing);
  });

  testWidgets('Settings displays confirmed calendar name',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);
    appState.confirmDisplayName('Kwame');
    appState.confirmCalendarTitle('Weekend ideas');

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );

    expect(find.text('Weekend ideas'), findsWidgets);
    expect(find.text('Kwame and Laura'), findsNothing);
  });

  testWidgets('Settings current calendar row opens rename dialog',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);
    appState.confirmCalendarTitle('Weekend ideas');

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );

    await tester
        .tap(find.byKey(const ValueKey('settings-current-calendar-row')));
    await tester.pumpAndSettle();

    expect(find.text('Rename calendar'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Weekend ideas'), findsOneWidget);
  });

  testWidgets('Saving calendar rename updates Settings header and AppState',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);
    appState.confirmCalendarTitle('Weekend ideas');

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: const Scaffold(
            body: Column(
              children: [
                LifeShuffleHeader(),
                Expanded(child: SettingsScreen()),
              ],
            ),
          ),
        ),
      ),
    );

    await tester
        .tap(find.byKey(const ValueKey('settings-current-calendar-row')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('rename-calendar-text-field')),
      '  Solo   getting out  ',
    );
    await tester.tap(find.byKey(const ValueKey('rename-calendar-save')));
    await tester.pumpAndSettle();

    expect(appState.calendarTitle, 'Solo getting out');
    expect(find.text('Solo getting out'), findsWidgets);
    expect(find.text('Weekend ideas'), findsNothing);

    final saved = PersistenceService.load(PlannerService.defaultActivities);
    expect(saved.calendarTitle, 'Solo getting out');
    expect(saved.calendarNameConfirmed, isTrue);
  });

  testWidgets('Empty calendar rename is rejected', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);
    appState.confirmCalendarTitle('Weekend ideas');

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );

    await tester
        .tap(find.byKey(const ValueKey('settings-current-calendar-row')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('rename-calendar-text-field')),
      '   ',
    );
    await tester.tap(find.byKey(const ValueKey('rename-calendar-save')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a calendar name.'), findsOneWidget);
    expect(find.text('Rename calendar'), findsOneWidget);
    expect(appState.calendarTitle, 'Weekend ideas');
  });

  testWidgets('Settings hides sync diagnostics when there is no sync error',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities);

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('settings-sync-diagnostics-card')),
      findsNothing,
    );
  });

  testWidgets('Settings shows safe sync diagnostics after a sync error',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(activities: PlannerService.defaultActivities)
      ..setSyncDiagnosticForTesting(
        status: 'Firestore permission denied',
        errorMessage: 'Firestore permission denied',
        attemptedAtMillis: 12345,
      );

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('settings-sync-diagnostics-card')),
      findsOneWidget,
    );
    expect(find.text("Can't access this calendar"), findsOneWidget);
    expect(
      find.text(
        'You may not have access to this calendar anymore. '
        'Ask the calendar owner to check sharing.',
      ),
      findsOneWidget,
    );
    expect(find.text('Firestore permission denied'), findsNothing);
    expect(find.text('Last attempt: 12345'), findsOneWidget);
    expect(find.textContaining('BEGIN:VCALENDAR'), findsNothing);
    expect(find.textContaining('private_key'), findsNothing);
  });

  testWidgets('Calendar load failure shows diagnostics and does not save local',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    var saveCallCount = 0;
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadAccessibleCalendars: (_) async {
        throw const FirestoreSyncException('Firestore permission denied');
      },
      saveSelectedFirestoreState: (_, __, ___) async {
        saveCallCount++;
        return FirestoreSyncResult.success();
      },
      upsertUserProfile: ({required userId, email, displayName}) async =>
          FirestoreSyncResult.success(),
    );

    appState.setUserId('owner_user');
    await appState.syncWithFirestore();

    expect(saveCallCount, 0);
    expect(appState.lastSyncErrorMessage, 'Firestore permission denied');
    expect(appState.syncMessage?.title, "Can't access this calendar");
    expect(appState.syncMessage?.body, isNot(contains('Firestore')));
    expect(appState.syncMessage?.body, isNot(contains('Firebase')));

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );

    expect(find.text("Can't access this calendar"), findsOneWidget);
    expect(find.text('Firestore permission denied'), findsNothing);
  });

  test('Member profile load failure keeps remote member metadata visible',
      () async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadAccessibleCalendars: (_) async => [
        _remoteCalendar(
          userId: 'owner_user',
          calendarId: 'shared_calendar',
          title: 'Shared week',
          ownerUserId: 'owner_user',
          memberUserIds: const ['owner_user', 'laura_user'],
          displayNameConfirmed: true,
          calendarNameConfirmed: true,
        ),
      ],
      saveSelectedFirestoreState: (_, __, ___) async =>
          FirestoreSyncResult.success(),
      upsertUserProfile: ({required userId, email, displayName}) async =>
          FirestoreSyncResult.success(),
      loadUserProfiles: (_) async {
        throw const FirestoreSyncException('Member profile lookup failed');
      },
    );

    appState.setUserId('owner_user');
    await appState.syncWithFirestore();

    expect(appState.calendarId, 'shared_calendar');
    expect(appState.calendarMemberUserIds, const ['owner_user', 'laura_user']);
    expect(appState.calendarMemberDisplayLabels, const ['You', 'laura_us...']);
    expect(appState.lastSyncErrorMessage, 'Member profile lookup failed');
    expect(appState.syncMessage?.title, 'Member names unavailable');
    expect(appState.syncMessage?.body,
        isNot(contains('Member profile lookup failed')));
  });

  test('Failed save shows a plain-language message and keeps local changes',
      () async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadAccessibleCalendars: (_) async => const [],
      saveSelectedFirestoreState: (_, __, ___) async =>
          FirestoreSyncResult.failure('Firebase unavailable'),
      upsertUserProfile: ({required userId, email, displayName}) async =>
          FirestoreSyncResult.success(),
    );

    appState.setUserId('owner_user');
    await appState.syncWithFirestore();

    expect(appState.lastSyncErrorMessage, 'Firebase unavailable');
    expect(appState.syncMessage, isNotNull);
    expect(appState.syncMessage!.title, "Couldn't save");
    expect(
      appState.syncMessage!.body,
      "Couldn't save just now. Your changes are still on this device.",
    );
    expect(appState.syncMessage!.body, isNot(contains('Firebase')));
    expect(appState.syncMessage!.actionLabel, 'Retry');
  });

  test('Permission denied never exposes raw Firebase exception text', () async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadAccessibleCalendars: (_) async {
        throw const FirestoreSyncException('Firestore permission denied');
      },
      saveSelectedFirestoreState: (_, __, ___) async =>
          FirestoreSyncResult.success(),
      upsertUserProfile: ({required userId, email, displayName}) async =>
          FirestoreSyncResult.success(),
    );

    appState.setUserId('owner_user');
    await appState.syncWithFirestore();

    final message = appState.syncMessage;
    expect(message, isNotNull);
    expect(message!.body, isNot(contains('Firestore')));
    expect(message.body, isNot(contains('Firebase')));
    expect(message.body, isNot(contains('permission-denied')));
    expect(message.title, "Can't access this calendar");
  });

  test('Successful sync clears any sync message', () async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadAccessibleCalendars: (_) async => const [],
      saveSelectedFirestoreState: (_, __, ___) async =>
          FirestoreSyncResult.success(),
      upsertUserProfile: ({required userId, email, displayName}) async =>
          FirestoreSyncResult.success(),
    );

    appState.setUserId('owner_user');
    await appState.syncWithFirestore();

    expect(appState.lastSyncErrorMessage, isNull);
    expect(appState.syncMessage, isNull);
    expect(appState.remoteUpdatedElsewhere, isFalse);
  });

  testWidgets('Settings sync diagnostics shows Retry and it re-syncs',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    // Both the implicit sync triggered by setUserId and the explicit await
    // below race each other, so they must agree on the outcome (fail) until
    // the test deliberately flips shouldFail after settling, avoiding any
    // ordering-dependent flakiness.
    var shouldFail = true;
    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadAccessibleCalendars: (_) async {
        if (shouldFail) {
          throw const FirestoreSyncException('Firebase unavailable');
        }
        return const [];
      },
      saveSelectedFirestoreState: (_, __, ___) async =>
          FirestoreSyncResult.success(),
      upsertUserProfile: ({required userId, email, displayName}) async =>
          FirestoreSyncResult.success(),
    );

    appState.setUserId('owner_user');
    await appState.syncWithFirestore();
    expect(appState.syncMessage?.actionLabel, 'Retry');

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(
          state: appState,
          child: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );

    final retryButton = find.byKey(const ValueKey('settings-sync-retry'));
    await tester.ensureVisible(retryButton);
    expect(retryButton, findsOneWidget);

    shouldFail = false;
    await tester.tap(retryButton);
    await tester.pumpAndSettle();

    expect(appState.syncMessage, isNull);
  });

  testWidgets(
      'Plan screen shows updated-elsewhere notice and dismiss clears it',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await PersistenceService.init();
    // Both calls in the first sync round (the implicit one from setUserId
    // and the explicit awaited one below) must observe the same remote
    // value, so the round is race-safe; the value is only bumped after that
    // round has fully settled.
    var remoteUpdatedAtMillis = 2000;
    FirestoreCalendar buildCalendar() => FirestoreCalendar(
          state: SavedState(
            activities: PlannerService.defaultActivities,
            seed: 0,
            updatedAtMillis: remoteUpdatedAtMillis,
            enabledMap: const {},
            checkinMap: const {},
            lockedMap: const {},
          ),
          metadata: CalendarMetadata(
            calendarId: 'owner_user_default',
            title: 'Kwame and Laura',
            ownerUserId: 'owner_user',
            memberUserIds: const ['owner_user'],
            createdAtMillis: remoteUpdatedAtMillis,
            updatedAtMillis: remoteUpdatedAtMillis,
          ),
        );

    final appState = AppState(
      activities: PlannerService.defaultActivities,
      loadAccessibleCalendars: (_) async => [buildCalendar()],
      saveSelectedFirestoreState: (_, __, ___) async =>
          FirestoreSyncResult.success(),
      upsertUserProfile: ({required userId, email, displayName}) async =>
          FirestoreSyncResult.success(),
    );

    appState.setUserId('owner_user');
    await appState.syncWithFirestore();
    expect(appState.remoteUpdatedElsewhere, isFalse);

    remoteUpdatedAtMillis = 9000;
    await appState.syncWithFirestore();
    expect(appState.remoteUpdatedElsewhere, isTrue);
    expect(appState.syncMessage?.title, 'Updated elsewhere');

    await tester.pumpWidget(
      MaterialApp(
        home: AppStateScope(state: appState, child: const PlanScreen()),
      ),
    );

    expect(
      find.byKey(const ValueKey('plan-sync-notice-card')),
 …83264 tokens truncated… []),
          now: DateTime(2026, 6, 18),
        );

        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
            find.byKey(const ValueKey('history-status-chart')), findsNothing);

        await tester.tap(find.text('Month'));
        await tester.pump();
        expect(
            find.byKey(const ValueKey('history-status-chart')), findsNothing);
      });

      testWidgets('Chart keeps existing History sections and day list',
          (tester) async {
        final date = DateTime(2026, 6, 17);
        await _pumpHistoryScreen(
          tester,
          _appStateWithHistory([
            _historyEntry(
              id: 'mixed',
              date: date,
              status: CheckStatus.done,
            ),
          ]),
          now: DateTime(2026, 6, 18),
        );
        await tester.tap(find.text('Week'));
        await tester.pump();

        expect(find.byKey(const ValueKey('history-category-breakdown')),
            findsOneWidget);
        expect(
            find.byKey(const ValueKey('history-streak-card')), findsOneWidget);
        expect(find.byKey(const ValueKey('history-insights-card')),
            findsOneWidget);
        final day = find.byKey(ValueKey('history-day-${_dateKey(date)}'));
        await tester.scrollUntilVisible(
          day,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(day, findsOneWidget);
      });
    });

    group('Category breakdown', () {
      testWidgets('Week view shows category breakdown from archived entries',
          (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final now = DateTime(2026, 6, 18);
        final history = [
          _historyEntry(
            id: 'w1',
            date: DateTime(2026, 6, 15),
            category: 'Outside',
            status: CheckStatus.done,
          ),
          _historyEntry(
            id: 'w2',
            date: DateTime(2026, 6, 16),
            category: 'Outside',
          ),
          _historyEntry(
            id: 'w3',
            date: DateTime(2026, 6, 17),
            category: 'Creative',
          ),
        ];

        await _pumpHistoryScreen(
          tester,
          _appStateWithHistory(history),
          now: now,
        );
        await tester.tap(find.text('Week'));
        await tester.pump();

        expect(
          find.byKey(const ValueKey('history-category-breakdown')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('history-category-Outside')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('history-category-Creative')),
          findsOneWidget,
        );
      });

      testWidgets('Month view shows category breakdown from archived entries',
          (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final now = DateTime(2026, 6, 18);
        final history = [
          _historyEntry(
            id: 'm1',
            date: DateTime(2026, 6, 5),
            category: 'Rest',
            status: CheckStatus.done,
          ),
          _historyEntry(
            id: 'm2',
            date: DateTime(2026, 6, 12),
            category: 'Creative',
          ),
        ];

        await _pumpHistoryScreen(
          tester,
          _appStateWithHistory(history),
          now: now,
        );
        await tester.tap(find.text('Month'));
        await tester.pump();

        expect(
          find.byKey(const ValueKey('history-category-breakdown')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('history-category-Rest')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('history-category-Creative')),
          findsOneWidget,
        );
      });

      testWidgets('Categories are ranked by planned count descending',
          (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final now = DateTime(2026, 6, 18);
        final history = [
          // Outside: 3 entries
          _historyEntry(
            id: 'o1',
            date: DateTime(2026, 6, 15),
            category: 'Outside',
          ),
          _historyEntry(
            id: 'o2',
            date: DateTime(2026, 6, 16),
            category: 'Outside',
          ),
          _historyEntry(
            id: 'o3',
            date: DateTime(2026, 6, 17),
            category: 'Outside',
          ),
          // Creative: 2 entries
          _historyEntry(
            id: 'c1',
            date: DateTime(2026, 6, 15),
            category: 'Creative',
          ),
          _historyEntry(
            id: 'c2',
            date: DateTime(2026, 6, 16),
            category: 'Creative',
          ),
          // Rest: 1 entry
          _historyEntry(
            id: 'r1',
            date: DateTime(2026, 6, 15),
            category: 'Rest',
          ),
        ];

        await _pumpHistoryScreen(
          tester,
          _appStateWithHistory(history),
          now: now,
        );
        await tester.tap(find.text('Week'));
        await tester.pump();

        final outside = find.byKey(const ValueKey('history-category-Outside'));
        final creative =
            find.byKey(const ValueKey('history-category-Creative'));
        final rest = find.byKey(const ValueKey('history-category-Rest'));
        expect(outside, findsOneWidget);
        expect(creative, findsOneWidget);
        expect(rest, findsOneWidget);
        // Outside(3) > Creative(2) > Rest(1): top-to-bottom = lowest dy first
        expect(
          tester.getTopLeft(outside).dy,
          lessThan(tester.getTopLeft(creative).dy),
        );
        expect(
          tester.getTopLeft(creative).dy,
          lessThan(tester.getTopLeft(rest).dy),
        );
      });

      testWidgets('Category completion percentage uses done=1 and partly=0.5',
          (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final now = DateTime(2026, 6, 18);
        // 4 planned: 1 done (1.0) + 1 partly (0.5) + 1 skipped + 1 unchecked
        // = round(1.5 / 4 * 100) = 38%
        final history = [
          _historyEntry(
            id: 'p1',
            date: DateTime(2026, 6, 15),
            category: 'Outside',
            status: CheckStatus.done,
          ),
          _historyEntry(
            id: 'p2',
            date: DateTime(2026, 6, 16),
            category: 'Outside',
            status: CheckStatus.partly,
          ),
          _historyEntry(
            id: 'p3',
            date: DateTime(2026, 6, 17),
            category: 'Outside',
            status: CheckStatus.skipped,
          ),
          _historyEntry(
            id: 'p4',
            date: DateTime(2026, 6, 18),
            category: 'Outside',
          ),
        ];

        await _pumpHistoryScreen(
          tester,
          _appStateWithHistory(history),
          now: now,
        );
        await tester.tap(find.text('Week'));
        await tester.pump();

        expect(
          find.byKey(const ValueKey('history-category-pct-Outside')),
          findsOneWidget,
        );
        expect(find.text('38%'), findsOneWidget);
      });

      testWidgets('Future archive entries are excluded from category stats',
          (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        // now=Jun 20 (Saturday); current week=Jun 15-21
        // Jun 21 (Sunday) is within the week but after today -> excluded
        final now = DateTime(2026, 6, 20);
        final history = [
          _historyEntry(
            id: 'past',
            date: DateTime(2026, 6, 17),
            category: 'Outside',
          ),
          _historyEntry(
            id: 'future',
            date: DateTime(2026, 6, 21),
            category: 'Creative',
          ),
        ];

        await _pumpHistoryScreen(
          tester,
          _appStateWithHistory(history),
          now: now,
        );
        await tester.tap(find.text('Week'));
        await tester.pump();

        expect(
          find.byKey(const ValueKey('history-category-Outside')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('history-category-Creative')),
          findsNothing,
        );
      });

      testWidgets('Empty week and month hide category breakdown',
          (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();

        await _pumpHistoryScreen(
          tester,
          _appStateWithHistory(const []),
          now: DateTime(2026, 6, 18),
        );

        await tester.tap(find.text('Week'));
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey('history-previous-period')),
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey('history-category-breakdown')),
          findsNothing,
        );

        await tester.tap(find.text('Month'));
        await tester.pump();
        await tester.tap(
          find.byKey(const ValueKey('history-previous-period')),
        );
        await tester.pump();
        expect(
          find.byKey(const ValueKey('history-category-breakdown')),
          findsNothing,
        );
      });

      testWidgets('Today mode shows no category breakdown (no regression)',
          (WidgetTester tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final history = [
          _historyEntry(
            id: 'today-entry',
            date: _today(),
            category: 'Outside',
          ),
        ];

        await _pumpHistoryScreen(tester, _appStateWithHistory(history));

        // Today mode: day cards visible, no category breakdown
        expect(
          find.byKey(const ValueKey('history-category-breakdown')),
          findsNothing,
        );
        expect(
          find.byKey(ValueKey('history-day-${_dateKey(_today())}')),
          findsOneWidget,
        );
      });
    });

    group('Streak tracking', () {
      testWidgets('shows No streaks yet when archive is empty', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final appState = _appStateWithHistory([]);
        await _pumpHistoryScreen(tester, appState);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('history-streak-card')),
          findsOneWidget,
        );
        expect(find.text('No streaks yet.'), findsOneWidget);
      });

      testWidgets('current streak counts consecutive done days up to today',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final today = _today();
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: today,
            status: CheckStatus.done,
            category: 'Health',
          ),
          _historyEntry(
            id: 'a2',
            date: today.subtract(const Duration(days: 1)),
            status: CheckStatus.done,
            category: 'Health',
          ),
          _historyEntry(
            id: 'a3',
            date: today.subtract(const Duration(days: 2)),
            status: CheckStatus.done,
            category: 'Health',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: today);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('history-streak-current')),
              )
              .data,
          '3 days',
        );
      });

      testWidgets('partly done counts toward streak', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final today = _today();
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: today,
            status: CheckStatus.partly,
            category: 'Health',
          ),
          _historyEntry(
            id: 'a2',
            date: today.subtract(const Duration(days: 1)),
            status: CheckStatus.partly,
            category: 'Health',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: today);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('history-streak-current')),
              )
              .data,
          '2 days',
        );
      });

      testWidgets('skipped does not extend streak', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final today = _today();
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: today,
            status: CheckStatus.done,
            category: 'Health',
          ),
          _historyEntry(
            id: 'a2',
            date: today.subtract(const Duration(days: 1)),
            status: CheckStatus.skipped,
            category: 'Health',
          ),
          _historyEntry(
            id: 'a3',
            date: today.subtract(const Duration(days: 2)),
            status: CheckStatus.done,
            category: 'Health',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: today);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('history-streak-current')),
              )
              .data,
          '1 day',
        );
      });

      testWidgets('unchecked day in the past breaks streak', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final today = _today();
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: today,
            status: CheckStatus.done,
            category: 'Health',
          ),
          _historyEntry(
            id: 'a2',
            date: today.subtract(const Duration(days: 1)),
            status: CheckStatus.none,
            category: 'Health',
          ),
          _historyEntry(
            id: 'a3',
            date: today.subtract(const Duration(days: 2)),
            status: CheckStatus.done,
            category: 'Health',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: today);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('history-streak-current')),
              )
              .data,
          '1 day',
        );
      });

      testWidgets('future dates are ignored in streak calculation',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final today = _today();
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: today.add(const Duration(days: 1)),
            status: CheckStatus.done,
            category: 'Health',
          ),
          _historyEntry(
            id: 'a2',
            date: today,
            status: CheckStatus.done,
            category: 'Health',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: today);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('history-streak-current')),
              )
              .data,
          '1 day',
        );
      });

      testWidgets('longest streak reflects best historical run',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final today = _today();
        final appState = _appStateWithHistory([
          // Old 4-day run
          _historyEntry(
            id: 'b1',
            date: today.subtract(const Duration(days: 10)),
            status: CheckStatus.done,
            category: 'Health',
          ),
          _historyEntry(
            id: 'b2',
            date: today.subtract(const Duration(days: 9)),
            status: CheckStatus.done,
            category: 'Health',
          ),
          _historyEntry(
            id: 'b3',
            date: today.subtract(const Duration(days: 8)),
            status: CheckStatus.done,
            category: 'Health',
          ),
          _historyEntry(
            id: 'b4',
            date: today.subtract(const Duration(days: 7)),
            status: CheckStatus.done,
            category: 'Health',
          ),
          // Current 2-day run
          _historyEntry(
            id: 'b5',
            date: today.subtract(const Duration(days: 1)),
            status: CheckStatus.done,
            category: 'Health',
          ),
          _historyEntry(
            id: 'b6',
            date: today,
            status: CheckStatus.done,
            category: 'Health',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: today);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('history-streak-best')),
              )
              .data,
          '4 days',
        );
        expect(
          tester
              .widget<Text>(
                find.byKey(const ValueKey('history-streak-current')),
              )
              .data,
          '2 days',
        );
      });
    });

    group('Insights / patterns', () {
      testWidgets(
          'insights card shows Patterns will appear when period has '
          'too little data for any insight', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        // 1 unchecked entry in the week → no active-day insight (0 done/partly),
        // no most-planned insight (top category has only 1, below threshold 2),
        // no best-completion, no comparison (no previous data), no weekday insight
        // (not enough global history) → insights list is empty → Patterns card.
        final now = DateTime(2026, 6, 18);
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: DateTime(2026, 6, 15),
            status: CheckStatus.none,
            category: 'Outside',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: now);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('history-insights-card')),
          findsOneWidget,
        );
        expect(
          find.text(
            'Patterns will appear once there is a little more history.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('active days insight counts done and partly days',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        // Thursday; current week = Mon Jun 15 – Sun Jun 21
        final now = DateTime(2026, 6, 18);
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: DateTime(2026, 6, 15),
            status: CheckStatus.done,
            category: 'Outside',
          ),
          _historyEntry(
            id: 'a2',
            date: DateTime(2026, 6, 16),
            status: CheckStatus.partly,
            category: 'Outside',
          ),
          // Skipped does not count as an active day.
          _historyEntry(
            id: 'a3',
            date: DateTime(2026, 6, 17),
            status: CheckStatus.skipped,
            category: 'Creative',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: now);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('history-insights-card')),
          findsOneWidget,
        );
        expect(
          find.text(
            'You had completed or partly completed activities on '
            '2 days this week.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('most active category insight shows top category',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final now = DateTime(2026, 6, 18);
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: DateTime(2026, 6, 15),
            category: 'Outside',
            status: CheckStatus.done,
          ),
          _historyEntry(
            id: 'a2',
            date: DateTime(2026, 6, 15),
            category: 'Outside',
            status: CheckStatus.done,
          ),
          _historyEntry(
            id: 'a3',
            date: DateTime(2026, 6, 16),
            category: 'Creative',
            status: CheckStatus.done,
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: now);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          find.text(
            'Your most planned category was Outside with 2 activities.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('best completion category insight shown when threshold met',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final now = DateTime(2026, 6, 18);
        // Health has 3 planned, all done → 100%. Creative has 1 → below
        // threshold of 3 so it is excluded from the best-completion insight.
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'h1',
            date: DateTime(2026, 6, 15),
            category: 'Health',
            status: CheckStatus.done,
          ),
          _historyEntry(
            id: 'h2',
            date: DateTime(2026, 6, 16),
            category: 'Health',
            status: CheckStatus.done,
          ),
          _historyEntry(
            id: 'h3',
            date: DateTime(2026, 6, 17),
            category: 'Health',
            status: CheckStatus.done,
          ),
          _historyEntry(
            id: 'c1',
            date: DateTime(2026, 6, 15),
            category: 'Creative',
            status: CheckStatus.done,
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: now);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          find.text('Your most completed category was Health at 100%.'),
          findsOneWidget,
        );
      });

      testWidgets(
          'no best completion insight when all categories are below threshold',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final now = DateTime(2026, 6, 18);
        // Only 2 planned per category → below threshold of 3.
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: DateTime(2026, 6, 15),
            category: 'Outside',
            status: CheckStatus.done,
          ),
          _historyEntry(
            id: 'a2',
            date: DateTime(2026, 6, 16),
            category: 'Outside',
            status: CheckStatus.done,
          ),
          _historyEntry(
            id: 'b1',
            date: DateTime(2026, 6, 15),
            category: 'Creative',
            status: CheckStatus.done,
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: now);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(find.textContaining('most completed category'), findsNothing);
      });

      testWidgets('week-over-week comparison shows correct counts',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        // Thursday June 18: current week = Jun 15–21; previous = Jun 8–14.
        final now = DateTime(2026, 6, 18);
        final appState = _appStateWithHistory([
          // Current week: 3 done/partly.
          _historyEntry(
            id: 'c1',
            date: DateTime(2026, 6, 15),
            status: CheckStatus.done,
            category: 'Outside',
          ),
          _historyEntry(
            id: 'c2',
            date: DateTime(2026, 6, 16),
            status: CheckStatus.done,
            category: 'Outside',
          ),
          _historyEntry(
            id: 'c3',
            date: DateTime(2026, 6, 17),
            status: CheckStatus.partly,
            category: 'Creative',
          ),
          // Previous week: 2 done/partly.
          _historyEntry(
            id: 'p1',
            date: DateTime(2026, 6, 8),
            status: CheckStatus.done,
            category: 'Outside',
          ),
          _historyEntry(
            id: 'p2',
            date: DateTime(2026, 6, 9),
            status: CheckStatus.done,
            category: 'Outside',
          ),
          _historyEntry(
            id: 'p3',
            date: DateTime(2026, 6, 10),
            status: CheckStatus.skipped,
            category: 'Creative',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: now);
        await tester.tap(find.text('Week'));
        await tester.pump();
        expect(
          find.text(
            'You completed or partly completed 3 activities this week, '
            'compared to 2 last week.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('month-over-month comparison shows correct counts',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final now = DateTime(2026, 6, 18);
        final appState = _appStateWithHistory([
          // Current month (June): 2 done.
          _historyEntry(
            id: 'm1',
            date: DateTime(2026, 6, 5),
            status: CheckStatus.done,
            category: 'Outside',
          ),
          _historyEntry(
            id: 'm2',
            date: DateTime(2026, 6, 10),
            status: CheckStatus.done,
            category: 'Creative',
          ),
          // Previous month (May): 1 done, 1 skipped.
          _historyEntry(
            id: 'p1',
            date: DateTime(2026, 5, 15),
            status: CheckStatus.done,
            category: 'Outside',
          ),
          _historyEntry(
            id: 'p2',
            date: DateTime(2026, 5, 20),
            status: CheckStatus.skipped,
            category: 'Creative',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: now);
        await tester.tap(find.text('Month'));
        await tester.pump();
        expect(
          find.text(
            'You completed or partly completed 2 activities this month, '
            'compared to 1 last month.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('future entries within the period are excluded from insights',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        // Today = Thursday June 18. Week = Jun 15–21. Jun 19 (Friday) is
        // still in the week but is a future date → must be excluded.
        final now = DateTime(2026, 6, 18);
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: DateTime(2026, 6, 15),
            status: CheckStatus.done,
            category: 'Outside',
          ),
          _historyEntry(
            id: 'f1',
            date: DateTime(2026, 6, 19),
            status: CheckStatus.done,
            category: 'Outside',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: now);
        await tester.tap(find.text('Week'));
        await tester.pump();
        // Only 1 active day (Jun 15). Jun 19 is future and excluded.
        expect(
          find.text(
            'You had completed or partly completed activities on '
            '1 day this week.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('insights card does not appear in Today mode',
          (tester) async {
        SharedPreferences.setMockInitialValues({});
        await PersistenceService.init();
        final now = DateTime(2026, 6, 18);
        final appState = _appStateWithHistory([
          _historyEntry(
            id: 'a1',
            date: DateTime(2026, 6, 15),
            status: CheckStatus.done,
            category: 'Outside',
          ),
        ]);
        await _pumpHistoryScreen(tester, appState, now: now);
        // Default mode is Today — insights card must not be in the tree.
        expect(
          find.byKey(const ValueKey('history-insights-card')),
          findsNothing,
        );
      });
    });
  });
}

FirestoreCalendar _remoteCalendar({
  required String userId,
  required bool displayNameConfirmed,
  required bool calendarNameConfirmed,
  String? calendarId,
  String title = 'Kwame and Laura',
  String? ownerUserId,
  List<String>? memberUserIds,
  bool introOnboardingCompleted = false,
  List<Activity>? activities,
  List<UserEventSource>? outsideEventSources,
}) {
  const updatedAtMillis = 2000;
  final resolvedCalendarId =
      calendarId ?? FirestoreSyncService.defaultCalendarId(userId);
  final resolvedOwnerUserId = ownerUserId ?? userId;
  final resolvedMemberUserIds = memberUserIds ?? [resolvedOwnerUserId];
  return FirestoreCalendar(
    state: SavedState(
      activities: activities ?? PlannerService.defaultActivities,
      seed: 0,
      updatedAtMillis: updatedAtMillis,
      displayName: displayNameConfirmed ? 'Remote User' : null,
      displayNameConfirmed: displayNameConfirmed,
      calendarTitle: title,
      calendarNameConfirmed: calendarNameConfirmed,
      introOnboardingCompleted: introOnboardingCompleted,
      enabledMap: const {},
      checkinMap: const {},
      lockedMap: const {},
      outsideEventSources: outsideEventSources ?? const [],
    ),
    metadata: CalendarMetadata(
      calendarId: resolvedCalendarId,
      title: title,
      ownerUserId: resolvedOwnerUserId,
      memberUserIds: resolvedMemberUserIds,
      createdAtMillis: updatedAtMillis,
      updatedAtMillis: updatedAtMillis,
    ),
  );
}

Future<List<UserProfile>> _loadProfilesForTest(List<String> userIds) async {
  const profiles = {
    'owner_user': UserProfile(
      uid: 'owner_user',
      emailLower: 'owner@example.com',
      displayName: 'Owner User',
    ),
    'laura_user': UserProfile(
      uid: 'laura_user',
      emailLower: 'laura@example.com',
      displayName: 'Laura',
    ),
    'kwame_user': UserProfile(
      uid: 'kwame_user',
      emailLower: 'kwame@example.com',
      displayName: 'Kwame',
    ),
    'member_123456789': UserProfile(
      uid: 'member_123456789',
      emailLower: 'laura.cormier@example.com',
      displayName: 'Laura Cormier',
    ),
  };
  return userIds.map((id) => profiles[id]).whereType<UserProfile>().toList();
}

Future<void> _completeOnboarding(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Get started'));
  await tester.pumpAndSettle();
}

Future<void> _pumpPlanScreen(WidgetTester tester, AppState appState) async {
  await tester.pumpWidget(
    MaterialApp(
      home: AppStateScope(
        state: appState,
        child: const Scaffold(
          backgroundColor: backgroundCream,
          body: PlanScreen(),
        ),
      ),
    ),
  );
}

void _captureClipboardText(ValueChanged<String?> onCopied) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (
    MethodCall methodCall,
  ) async {
    if (methodCall.method == 'Clipboard.setData') {
      final arguments = methodCall.arguments;
      if (arguments is Map) {
        onCopied(arguments['text'] as String?);
      }
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
}

Future<void> _pumpProgressScreen(WidgetTester tester, AppState appState) async {
  await tester.pumpWidget(
    MaterialApp(
      home: AppStateScope(
        state: appState,
        child: const Scaffold(
          backgroundColor: backgroundCream,
          body: ProgressScreen(),
        ),
      ),
    ),
  );
}

Future<void> _pumpHistoryScreen(
  WidgetTester tester,
  AppState appState, {
  DateTime? now,
}) async {
  await tester.pumpWidget(
    MaterialApp(home: HistoryScreen(appState: appState, now: now)),
  );
}

DayPlan _summaryDay(
  DateTime date,
  List<CheckStatus> statuses, {
  List<int>? difficulties,
  List<String>? titles,
  List<String>? categories,
  List<String>? timeSlots,
}) {
  return DayPlan(
    date: date,
    activities: [
      for (var i = 0; i < statuses.length; i++)
        PlannedActivity(
          activity: Activity(
            id: '${date.toIso8601String()}-$i',
            title: titles?[i] ?? 'Activity $i',
            category: categories?[i] ?? (i.isEven ? 'Outside' : 'Creative'),
            durationMinutes: 30,
            difficulty: difficulties?[i] ?? 3,
          ),
          timeSlot: timeSlots?[i] ?? '9:00 AM',
          status: statuses[i],
        ),
    ],
  );
}

PlanHistoryEntry _historyEntry({
  required String id,
  required DateTime date,
  String? title,
  String timeSlot = '9:00 AM',
  String category = 'Outside',
  CheckStatus status = CheckStatus.none,
  int difficulty = 3,
  bool removed = false,
}) {
  final dateOnly = DateTime(date.year, date.month, date.day);
  final dateKey = _dateKey(dateOnly);
  return PlanHistoryEntry(
    occurrenceKey: '$dateKey:$id',
    date: dateOnly,
    sourceActivityId: id,
    title: title ?? 'Archived $id',
    timeSlot: timeSlot,
    durationMinutes: 30,
    category: category,
    difficulty: difficulty,
    energy: 'medium',
    social: 'either',
    status: status,
    removed: removed,
    createdAtMillis: 1000,
    updatedAtMillis: 1000,
  );
}

AppState _appStateWithHistory(
  List<PlanHistoryEntry> entries, {
  List<Activity> activities = const [],
}) {
  return AppState(
    activities: activities,
    savedState: SavedState(
      activities: activities,
      seed: 0,
      updatedAtMillis: 1000,
      planHistory: {
        for (final entry in entries) entry.occurrenceKey: entry,
      },
      enabledMap: const {},
      checkinMap: const {},
      lockedMap: const {},
    ),
  );
}

void _expectDifficultyCardCounts({
  required ValueKey<String> cardKey,
  required DifficultyProgressSummary summary,
}) {
  final card = find.byKey(cardKey);
  expect(
    find.descendant(of: card, matching: find.text('${summary.planned}')),
    findsAtLeastNWidgets(1),
  );
  expect(
    find.descendant(of: card, matching: find.text('${summary.done}')),
    findsAtLeastNWidgets(1),
  );
  expect(
    find.descendant(of: card, matching: find.text('${summary.partly}')),
    findsAtLeastNWidgets(1),
  );
  expect(
    find.descendant(of: card, matching: find.text('${summary.skipped}')),
    findsAtLeastNWidgets(1),
  );
}

void _expectSummaryCardCounts({
  required ValueKey<String> cardKey,
  required ProgressSummary summary,
}) {
  final card = find.byKey(cardKey);
  expect(
    find.descendant(of: card, matching: find.text('${summary.planned}')),
    findsAtLeastNWidgets(1),
  );
  expect(
    find.descendant(of: card, matching: find.text('${summary.done}')),
    findsAtLeastNWidgets(1),
  );
  expect(
    find.descendant(of: card, matching: find.text('${summary.partly}')),
    findsAtLeastNWidgets(1),
  );
  expect(
    find.descendant(of: card, matching: find.text('${summary.skipped}')),
    findsAtLeastNWidgets(1),
  );
  expect(
    find.descendant(of: card, matching: find.text('${summary.unchecked}')),
    findsAtLeastNWidgets(1),
  );
}

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// The [DayPlan] from [appState.weekPlan] matching [matches], regenerating
/// (a non-arbitrary seed search, like elsewhere in this file) up to
/// [maxAttempts] times until that day's plan template happens to land at
/// least one activity on it. The daily template randomly skips 2-4 of the 7
/// days, so a single attempt occasionally lands on an empty day; regenerate
/// only reshuffles activities, never the dates themselves, so [matches]
/// keeps finding the same calendar day across attempts.
DayPlan _dayWithActivities(
  AppState appState,
  bool Function(DayPlan) matches, {
  int maxAttempts = 50,
}) {
  for (var i = 0; i < maxAttempts; i++) {
    final day = appState.weekPlan.firstWhere(matches);
    if (day.activities.isNotEmpty) return day;
    appState.regenerate();
  }
  throw StateError('No attempt produced activities matching the predicate');
}

/// Today's [DayPlan], guaranteed to have at least one activity. A freshly
/// generated range never contains a past day, so today is the only
/// check-in-able day available to widget tests that need to tap Done/
/// Partly/Skipped.
DayPlan _todayWithActivities(AppState appState, {int maxAttempts = 50}) =>
    _dayWithActivities(appState, (d) => d.isToday, maxAttempts: maxAttempts);

String _dateKey(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

List<String> _planSignature(AppState appState) {
  final result = <String>[];
  for (var dayIndex = 0; dayIndex < appState.weekPlan.length; dayIndex++) {
    final day = appState.weekPlan[dayIndex];
    for (final planned in day.activities) {
      result.add(
        '$dayIndex:${planned.activity.id}:${planned.timeSlot}:'
        '${planned.status.name}:${planned.locked}',
      );
    }
  }
  return result;
}

List<String> _dayPlanSignature(List<DayPlan> plan) {
  final result = <String>[];
  for (var dayIndex = 0; dayIndex < plan.length; dayIndex++) {
    for (final planned in plan[dayIndex].activities) {
      result.add('$dayIndex:${planned.activity.id}:${planned.timeSlot}');
    }
  }
  return result;
}

Activity _dailyIcsActivity() => Activity(
      id: 'daily-ics-activity',
      title: 'Daily ICS activity',
      category: 'Outside',
      durationMinutes: 30,
      maxPerWeek: 7,
      allowedWeekdays: Activity.allWeekdays,
      mustIncludeInPlans: true,
    );

int _icsEventCount(String ics) =>
    RegExp(r'^BEGIN:VEVENT$', multiLine: true).allMatches(ics).length;

List<int> _hardDayIndexes(List<DayPlan> plan) {
  final result = <int>[];
  for (var dayIndex = 0; dayIndex < plan.length; dayIndex++) {
    if (plan[dayIndex].activities.any(
          (planned) => planned.activity.difficulty >= 4,
        )) {
      result.add(dayIndex);
    }
  }
  return result;
}
