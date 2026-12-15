import 'package:flashhh_cards/app/app.dart';
import 'package:flashhh_cards/app/dependencies.dart';
import 'package:flashhh_cards/app/theme/app_theme.dart';
import 'package:flashhh_cards/core/analytics/analytics_client.dart';
import 'package:flashhh_cards/core/storage/database/app_database.dart';
import 'package:flashhh_cards/core/storage/preferences/preferences_repository.dart';
import 'package:flashhh_cards/features/ai_generation/domain/heuristic_flashcard_generator.dart';
import 'package:flashhh_cards/features/authentication/data/local_account_seeder.dart';
import 'package:flashhh_cards/features/decks/data/drift_deck_repository.dart';
import 'package:flashhh_cards/features/flashcards/data/drift_flashcard_repository.dart';
import 'package:flashhh_cards/features/flashcards/domain/flashcard.dart';
import 'package:flashhh_cards/features/insights/domain/insight_models.dart';
import 'package:flashhh_cards/features/insights/presentation/widgets/activity_heatmap.dart';
import 'package:flashhh_cards/features/insights/presentation/widgets/retention_chart.dart';
import 'package:flashhh_cards/features/study/domain/study_models.dart';
import 'package:flashhh_cards/features/study/presentation/study_session_controller.dart';
import 'package:flashhh_cards/features/study/presentation/widgets/study_card_stage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';
import '../support/pump_app.dart';

const _cards = [
  ('What is a cell?', 'The basic unit of life.'),
  ('What is DNA?', 'The molecule that carries genetic information.'),
  ('What is ATP?', 'The energy currency of the cell.'),
  ('What is osmosis?', 'Water moving across a membrane.'),
];

/// Seeds a guest with one deck of four new (due) cards and opens the app.
Future<AppDatabase> _launch(
  WidgetTester tester, {
  List<Override> overrides = const [],
}) async {
  final database = widgetMemoryDatabase();
  addTearDown(database.close);
  final clock = FakeClock(DateTime.utc(2026, 6, 15, 12));
  final ids = SequentialIdGenerator();
  final logger = RecordingLogger();
  await tester.runAsync(() async {
    final user = await LocalAccountSeeder(
      database: database,
      ids: ids,
      clock: clock,
      logger: logger,
    ).ensureGuestAccount();
    final deck = await DriftDeckRepository(
      database: database,
      ids: ids,
      clock: clock,
      logger: logger,
    ).createDeck(ownerId: user.id, name: 'Biology', description: '');
    final cards = DriftFlashcardRepository(
      database: database,
      ids: ids,
      clock: clock,
      logger: logger,
    );
    for (final (question, answer) in _cards) {
      await cards.create(
        NewFlashcard(deckId: deck.id, question: question, answer: answer),
      );
    }
    await DriftPreferencesRepository(
      database,
      logger,
    ).setOnboardingCompleted(completed: true);
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        clockProvider.overrideWithValue(clock),
        idGeneratorProvider.overrideWithValue(ids),
        analyticsClientProvider.overrideWithValue(const NoOpAnalyticsClient()),
        ...overrides,
      ],
      child: const FlashhhApp(),
    ),
  );
  return database;
}

Future<void> _openStudy(WidgetTester tester) async {
  await pumpUntilFound(tester, find.text('Study 4 due cards'));
  await tester.tap(find.text('Study 4 due cards'));
  await pumpUntilFound(tester, find.text('What is a cell?'));
}

Future<List<ReviewResultRow>> _reviews(
  WidgetTester tester,
  AppDatabase database,
) async {
  final rows = await tester.runAsync(
    () => database.select(database.reviewResults).get(),
  );
  return rows ?? const [];
}

Future<void> _finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

void main() {
  group('study', () {
    testWidgets('a rapid double tap on a grade records one review', (
      tester,
    ) async {
      final database = await _launch(tester);
      await _openStudy(tester);

      await tester.tap(find.text('Show answer'));
      await pumpUntilFound(tester, find.text('The basic unit of life.'));
      await tester.pumpAndSettle();

      final good = find.text('Good');
      await tester.tap(good);
      await tester.tap(good, warnIfMissed: false);
      await pumpUntilFound(tester, find.text('What is DNA?'));
      await tester.pumpAndSettle();

      expect(await _reviews(tester, database), hasLength(1));
      expect(find.text('2 of 4'), findsOneWidget);
      await _finish(tester);
    });

    testWidgets('two overlapping grade calls record one review', (
      tester,
    ) async {
      final database = await _launch(tester);
      await _openStudy(tester);
      await tester.tap(find.text('Show answer'));
      await pumpUntilFound(tester, find.text('The basic unit of life.'));
      await tester.pumpAndSettle();

      // Bypass the UI (which also swaps the grade bar out) to prove the
      // controller itself refuses a second grade while one is in flight.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(StudyCardStage)),
      );
      final controller = container.read(
        studySessionControllerProvider(const StudySessionArgs()).notifier,
      );
      final first = controller.grade(RecallGrade.good);
      final second = controller.grade(RecallGrade.again);
      await tester.runAsync(() => Future.wait([first, second]));
      await pumpUntilFound(tester, find.text('What is DNA?'));
      await tester.pumpAndSettle();

      final reviews = await _reviews(tester, database);
      expect(reviews, hasLength(1));
      expect(reviews.single.grade, 'good');
      await _finish(tester);
    });

    testWidgets('keyboard: grades are ignored until the answer is shown', (
      tester,
    ) async {
      final database = await _launch(tester);
      await _openStudy(tester);
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pumpAndSettle();
      expect(await _reviews(tester, database), isEmpty);
      expect(find.text('Show answer'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await pumpUntilFound(tester, find.text('The basic unit of life.'));
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await pumpUntilFound(tester, find.text('What is DNA?'));
      await tester.pumpAndSettle();

      final reviews = await _reviews(tester, database);
      expect(reviews, hasLength(1));
      expect(reviews.single.grade, 'good');
      await _finish(tester);
    });

    testWidgets('grading mid-flip interrupts cleanly and advances', (
      tester,
    ) async {
      final database = await _launch(tester);
      await _openStudy(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Show answer'));
      // Partway through the flip: the grade bar is already live.
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(find.text('Again'));
      await tester.pump(const Duration(milliseconds: 30));
      // And reveal the next card while the previous one is still leaving.
      await pumpUntilFound(tester, find.text('What is DNA?'));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final reviews = await _reviews(tester, database);
      expect(reviews, hasLength(1));
      expect(reviews.single.grade, 'again');
      expect(
        find.text('The molecule that carries genetic information.'),
        findsOneWidget,
      );
      await _finish(tester);
    });

    testWidgets('dragging a revealed card right past the threshold grades '
        'it Good', (tester) async {
      final database = await _launch(tester);
      await _openStudy(tester);
      await tester.tap(find.text('Show answer'));
      await pumpUntilFound(tester, find.text('The basic unit of life.'));
      await tester.pumpAndSettle();

      final stage = find.byType(StudyCardStage);
      final width = tester.getSize(stage).width;
      await tester.drag(stage, Offset(width * 0.45, 0));
      await pumpUntilFound(tester, find.text('What is DNA?'));
      await tester.pumpAndSettle();

      final reviews = await _reviews(tester, database);
      expect(reviews, hasLength(1));
      expect(reviews.single.grade, 'good');
      await _finish(tester);
    });

    testWidgets('a short drag springs back without grading', (tester) async {
      final database = await _launch(tester);
      await _openStudy(tester);
      await tester.tap(find.text('Show answer'));
      await pumpUntilFound(tester, find.text('The basic unit of life.'));
      await tester.pumpAndSettle();

      await tester.timedDrag(
        find.byType(StudyCardStage),
        const Offset(40, 0),
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();

      expect(await _reviews(tester, database), isEmpty);
      expect(find.text('The basic unit of life.'), findsOneWidget);
      await _finish(tester);
    });

    testWidgets('reduced motion reveals without any 3D rotation', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await _launch(tester);
      await _openStudy(tester);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Show answer'));
      for (var frame = 0; frame < 12; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final transforms = tester.widgetList<Transform>(
          find.descendant(
            of: find.byType(StudyCardStage),
            matching: find.byType(Transform),
          ),
        );
        for (final transform in transforms) {
          // Entry (0, 2) is non-zero only when rotated about the Y axis.
          expect(transform.transform.entry(0, 2), closeTo(0, 1e-9));
        }
      }
      await tester.pumpAndSettle();
      expect(find.text('The basic unit of life.'), findsOneWidget);
      await _finish(tester);
    });
  });

  group('quiz', () {
    testWidgets('answers stay unmarked until results, and a double submit '
        'records once', (tester) async {
      final database = await _launch(tester);
      await pumpUntilFound(tester, find.text('Take a quiz'));
      await tester.tap(find.text('Take a quiz'));
      await pumpUntilFound(tester, find.text('Prove what you know'));
      await tester.tap(find.text('Multiple choice'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Start quiz'));
      await pumpUntilFound(tester, find.text('1 of 4'));
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pump();
      final submit = find.widgetWithText(FilledButton, 'Submit answer');
      await tester.tap(submit);
      await tester.tap(submit, warnIfMissed: false);
      await pumpUntilFound(tester, find.text('2 of 4'));
      await tester.pumpAndSettle();

      final answers = await tester.runAsync(
        () => database.select(database.quizAnswers).get(),
      );
      expect(answers, hasLength(1));
      // No correctness feedback during the exam.
      expect(find.textContaining('Correct'), findsNothing);
      expect(find.textContaining('Incorrect'), findsNothing);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget); // End quiz only
      await _finish(tester);
    });
  });

  testWidgets('generated drafts show real stages and are not saved until '
      'approved', (tester) async {
    final heuristic = HeuristicAiFlashcardGenerator(maxCards: 8);
    final database = await _launch(
      tester,
      overrides: [
        aiFlashcardGeneratorProvider.overrideWithValue(heuristic),
        heuristicAiFlashcardGeneratorProvider.overrideWithValue(heuristic),
      ],
    );
    Future<int> cardCount() async => (await tester.runAsync(
      () => database.select(database.flashcards).get(),
    ))!.length;
    final before = await cardCount();

    await pumpUntilFound(tester, find.byTooltip('Import PDF'));
    await tester.tap(find.byTooltip('Import PDF'));
    await pumpUntilFound(
      tester,
      find.widgetWithText(TextButton, 'Paste notes'),
    );
    await tester.tap(find.widgetWithText(TextButton, 'Paste notes'));
    await pumpUntilFound(
      tester,
      find.widgetWithText(FilledButton, 'Generate drafts'),
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Caching');
    await tester.enterText(
      fields.at(1),
      'Caching stores expensive results for reuse. '
      'A cache hit returns a stored value without recomputation. '
      'A cache miss loads data from the source of truth. '
      'TTL policies expire entries after a fixed duration.',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Generate drafts'));
    await pumpUntilFound(tester, find.text('Review drafts'));
    await tester.pumpAndSettle();

    expect(find.textContaining('written on this device'), findsOneWidget);
    expect(find.text('Nothing is saved until you approve'), findsOneWidget);
    expect(find.text('On-device draft'), findsWidgets);
    expect(find.textContaining('%'), findsNothing);
    expect(await cardCount(), before);
    await _finish(tester);
  });

  testWidgets('heatmap cells announce their date and counts', (tester) async {
    final semantics = tester.ensureSemantics();
    final start = DateTime(2026, 6, 1);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ActivityHeatmap(
            days: [
              for (var i = 0; i < 14; i++)
                StudyDayActivity(
                  day: start.add(Duration(days: i)),
                  reviewCount: i == 3 ? 6 : 0,
                  quizAnswerCount: i == 3 ? 2 : 0,
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp(r'4 Jun.*6 reviews.*2 quiz answers')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('retention chart plots only days with graded answers', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final start = DateTime(2026, 6, 1);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: RetentionChart(
            points: [
              RetentionPoint(
                day: start,
                attempts: 5,
                successes: 4,
                accuracy: 0.8,
              ),
              RetentionPoint(
                day: start.add(const Duration(days: 1)),
                attempts: 0,
                successes: 0,
                accuracy: 0,
              ),
              RetentionPoint(
                day: start.add(const Duration(days: 2)),
                attempts: 2,
                successes: 1,
                accuracy: 0.5,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Headline is the pooled figure, not an average of daily percentages.
    expect(find.text('71%'), findsOneWidget);
    expect(find.text('recalled · 5 of 7 graded'), findsOneWidget);
    expect(find.bySemanticsLabel('2 Jun · no graded answers'), findsOneWidget);
    expect(find.bySemanticsLabel('1 Jun · 80% · 4 of 5'), findsOneWidget);

    await tester.tap(find.text('Show as list'));
    await tester.pumpAndSettle();
    expect(find.text('4 of 5'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('0 of 0'), findsNothing);
    semantics.dispose();
  });

  group('responsive layout', () {
    testWidgets('home places vitals beside the focus card on wide screens', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await _launch(tester);
      await pumpUntilFound(tester, find.text('Due today'));
      await tester.pumpAndSettle();

      final focus = tester.getTopLeft(find.text("Today's review"));
      final due = tester.getTopLeft(find.text('Due today'));
      expect(due.dx, greaterThan(focus.dx + 200));
      expect(find.text('Biology'), findsOneWidget);
      await _finish(tester);
    });

    testWidgets('study survives a small phone at 200% text', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _launch(tester);
      await pumpUntilFound(tester, find.text('Study 4 due cards'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Study 4 due cards'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Study 4 due cards'));
      await pumpUntilFound(tester, find.text('What is a cell?'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show answer'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Good'), findsOneWidget);
      await _finish(tester);
    });

    testWidgets('deck detail and an exam survive a small phone at 200% text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _launch(tester);
      await pumpUntilFound(tester, find.text('Take a quiz'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Biology'),
        200,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Biology'));
      await pumpUntilFound(tester, find.text('Study deck'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Quiz this deck'));
      await pumpUntilFound(tester, find.text('Prove what you know'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Multiple choice'),
        200,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Multiple choice'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Start quiz'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Start quiz'));
      await pumpUntilFound(tester, find.text('1 of 4'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('A'), findsOneWidget);
      await _finish(tester);
    });
  });
}
