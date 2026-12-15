// Headless screenshot capture for design review.
//
// Run: flutter test tool/screenshots/capture_test.dart \
//        --dart-define=SHOT_DIR=/absolute/output/dir
//
// Seeds realistic data through the real repositories (in-memory SQLite),
// drives GoRouter, and writes PNGs of each screen in light and dark mode.
// Not part of `flutter test` (lives outside test/).
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flashhh_cards/app/app.dart';
import 'package:flashhh_cards/app/dependencies.dart';
import 'package:flashhh_cards/app/router/app_router.dart';
import 'package:flashhh_cards/core/analytics/analytics_client.dart';
import 'package:flashhh_cards/features/flashcards/domain/flashcard.dart';
import 'package:flashhh_cards/features/study/domain/study_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart';
import '../../test/support/pump_app.dart' show widgetMemoryDatabase;

const _outDir = String.fromEnvironment('SHOT_DIR', defaultValue: 'build/shots');
const _prefix = String.fromEnvironment('SHOT_PREFIX', defaultValue: '');

Future<void> _loadFonts() async {
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final material = '$flutterRoot/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = file.readAsBytesSync();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
    }
    await loader.load();
  }

  await load('Roboto', [
    for (final w in ['Regular', 'Medium', 'Bold']) '$material/Roboto-$w.ttf',
  ]);
  await load('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
  final fontDir = Directory('assets/fonts');
  if (fontDir.existsSync()) {
    await load('Figtree', [
      for (final w in [400, 500, 600, 700]) 'assets/fonts/Figtree-$w.ttf',
    ]);
    await load('BricolageGrotesque', [
      for (final w in [500, 600, 700, 800])
        'assets/fonts/BricolageGrotesque-$w.ttf',
    ]);
  }
}

final _boundaryKey = GlobalKey();

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary =
        _boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_outDir/$_prefix$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// Alternates real async time (for SQLite work) with fake frame time.
Future<void> _settle(WidgetTester tester, [int frames = 30]) async {
  for (var i = 0; i < frames; i++) {
    if (i % 3 == 0) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 8)),
      );
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
}

const _decks =
    <(String, String, List<(String, String, FlashcardCardType, List<String>)>)>[
      (
        'System design',
        'Scalability, storage and distributed systems for interviews.',
        [
          (
            'What is sharding?',
            'Splitting one dataset across several databases so each holds a slice of the rows.',
            FlashcardCardType.basic,
            ['storage'],
          ),
          (
            'A {{c1::load balancer}} spreads requests across healthy servers.',
            '',
            FlashcardCardType.cloze,
            ['networking'],
          ),
          (
            'What does the CAP theorem state?',
            'During a network partition a distributed store must choose between consistency and availability.',
            FlashcardCardType.basic,
            ['theory'],
          ),
          (
            'Why add a cache in front of a database?',
            'To serve repeated reads from memory, cutting latency and database load. Invalidation becomes the hard part.',
            FlashcardCardType.basic,
            ['storage'],
          ),
          (
            'Write-ahead log',
            'An append-only record of changes written before they are applied, so a crash can be replayed.',
            FlashcardCardType.reverse,
            ['storage'],
          ),
          (
            'What is a message queue for?',
            'Decoupling producers from consumers so work can be buffered, retried and processed asynchronously.',
            FlashcardCardType.basic,
            ['networking'],
          ),
          (
            'Explain consistent hashing.',
            'Keys and nodes map onto a ring; each key belongs to the next node clockwise. Adding or removing a node moves only its neighbours\' keys instead of reshuffling everything, which keeps cache hit rates stable during scaling events.',
            FlashcardCardType.basic,
            ['theory'],
          ),
        ],
      ),
      (
        'Dart & Flutter',
        'Rendering pipeline, state and async.',
        [
          (
            'What does const do for a widget?',
            'It lets Flutter reuse a canonical instance and skip rebuilding that subtree.',
            FlashcardCardType.basic,
            ['widgets'],
          ),
          (
            'What is an Isolate?',
            'An independent Dart worker with its own memory heap; isolates communicate by message passing.',
            FlashcardCardType.basic,
            ['async'],
          ),
          (
            'The three trees are widgets, {{c1::elements}} and render objects.',
            '',
            FlashcardCardType.cloze,
            ['rendering'],
          ),
          (
            'When should you use a RepaintBoundary?',
            'When a subtree repaints often and independently of its surroundings, so its layer can be cached.',
            FlashcardCardType.basic,
            ['rendering'],
          ),
          (
            'What does setState do?',
            'Marks the element dirty so its build method runs in the next frame.',
            FlashcardCardType.basic,
            ['widgets'],
          ),
        ],
      ),
      (
        'Algorithms',
        'Complexity, graphs and dynamic programming.',
        [
          (
            'Which structure follows FIFO?',
            'Queue',
            FlashcardCardType.basic,
            ['structures'],
          ),
          (
            'Binary search complexity?',
            'O(log n)',
            FlashcardCardType.basic,
            ['complexity'],
          ),
          (
            'Which structure follows LIFO?',
            'Stack',
            FlashcardCardType.basic,
            ['structures'],
          ),
          (
            'Dijkstra\'s algorithm finds…',
            'Shortest paths from one source in a graph with non-negative edge weights.',
            FlashcardCardType.basic,
            ['graphs'],
          ),
          (
            'Hash map average lookup?',
            'O(1)',
            FlashcardCardType.basic,
            ['complexity'],
          ),
          (
            'Merge sort worst case?',
            'O(n log n)',
            FlashcardCardType.basic,
            ['complexity'],
          ),
        ],
      ),
    ];

Future<ProviderContainer> _boot(
  WidgetTester tester, {
  required FakeClock clock,
  required bool onboarded,
  ThemeMode mode = ThemeMode.light,
  bool seed = false,
}) async {
  tester.view.physicalSize = const Size(390 * 2, 844 * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final database = widgetMemoryDatabase();
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
      clockProvider.overrideWithValue(clock),
      idGeneratorProvider.overrideWithValue(SequentialIdGenerator()),
      analyticsClientProvider.overrideWithValue(const NoOpAnalyticsClient()),
    ],
  );
  await tester.runAsync(() async {
    final prefs = container.read(preferencesRepositoryProvider);
    await prefs.setThemeMode(mode);
    if (onboarded) {
      await prefs.setOnboardingCompleted(completed: true);
    }
    if (seed) {
      await _seed(container, clock);
    }
  });
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundaryKey,
      child: UncontrolledProviderScope(
        container: container,
        child: const FlashhhApp(),
      ),
    ),
  );
  await _settle(tester);
  return container;
}

Future<void> _seed(ProviderContainer container, FakeClock clock) async {
  final account = await container.read(localAccountProvider.future);
  final decks = container.read(deckRepositoryProvider);
  final cards = container.read(flashcardRepositoryProvider);
  final study = container.read(studyRepositoryProvider);
  final base = clock.now();
  clock.set(base.subtract(const Duration(days: 30)));
  final created = <String, List<Flashcard>>{};
  for (final (name, description, items) in _decks) {
    final deck = await decks.createDeck(
      ownerId: account.id,
      name: name,
      description: description,
    );
    created[deck.id] = [
      for (final (q, a, type, tags) in items)
        await cards.create(
          NewFlashcard(
            deckId: deck.id,
            question: q,
            answer: a,
            cardType: type,
            tags: tags,
          ),
        ),
    ];
  }
  // Review history over the last weeks.
  const pattern = [1, 0, 1, 1, 0, 1, 1, 1, 0, 1, 1, 0, 0, 1, 1, 1, 1, 0, 1, 1];
  final all = created.values.expand((list) => list).toList();
  for (var d = 0; d < pattern.length; d++) {
    if (pattern[d] == 0) {
      continue;
    }
    clock.set(base.subtract(Duration(days: pattern.length - d)));
    final session = await study.startSession(
      deckId: null,
      mode: StudySessionMode.review,
    );
    for (var i = 0; i < 2 + (d % 3); i++) {
      final card = all[(d * 3 + i) % all.length];
      final grade = RecallGrade.values[(d + i) % 4];
      await study.gradeCard(
        sessionId: session.id,
        cardId: card.id,
        grade: grade,
        elapsedMilliseconds: 4000,
      );
    }
    await study.completeSession(session.id);
  }
  clock.set(base);
}

void main() {
  setUpAll(() async {
    await _loadFonts();
    // Capture as a touch device would render: no keyboard focus rings.
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTouch;
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    final suffix = mode == ThemeMode.dark ? '-dark' : '';

    testWidgets('onboarding$suffix', (tester) async {
      // flutter_test swaps elevation shadows for black outlines; render the
      // real ones so captures match a device (restored before the test ends).
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 18));
      await _boot(tester, clock: clock, onboarded: false, mode: mode);
      await _shot(tester, '01-onboarding$suffix');
      debugDisableShadows = true;
    });

    testWidgets('journeys$suffix', (tester) async {
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = true);
      final clock = FakeClock(DateTime.utc(2026, 12, 15, 18));
      final container = await _boot(
        tester,
        clock: clock,
        onboarded: true,
        mode: mode,
        seed: true,
      );
      final router = container.read(goRouterProvider);
      await _settle(tester, 40);
      await _shot(tester, '02-home$suffix');

      unawaited(router.push('/decks'));
      await _settle(tester);
      await _shot(tester, '03-decks$suffix');

      final deckId = await tester.runAsync(() async {
        final account = await container.read(localAccountProvider.future);
        final decks = await container
            .read(deckRepositoryProvider)
            .listDecks(ownerId: account.id);
        return decks.firstWhere((d) => d.name == 'System design').id;
      });
      unawaited(router.push('/decks/$deckId'));
      await _settle(tester, 40);
      await _shot(tester, '04-deck-detail$suffix');

      unawaited(router.push('/study/$deckId'));
      await _settle(tester, 40);
      await _shot(tester, '05-study-question$suffix');
      final reveal = find.text('Show answer');
      if (reveal.evaluate().isNotEmpty) {
        await tester.tap(reveal.first);
        await _settle(tester, 20);
        await _shot(tester, '06-study-answer$suffix');
        // Grade through the queue to reach the summary.
        for (var i = 0; i < 12; i++) {
          final good = find.text('Good');
          if (good.evaluate().isEmpty) break;
          await tester.tap(good.first);
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)),
          );
          await _settle(tester, 12);
          final next = find.text('Show answer');
          if (next.evaluate().isEmpty) break;
          await tester.tap(next.first);
          await _settle(tester, 12);
        }
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await _settle(tester, 40);
        await _shot(tester, '07-study-summary$suffix');
      }

      router.go('/quiz?deckId=$deckId');
      await _settle(tester, 30);
      await _shot(tester, '08-quiz-setup$suffix');
      final start = find.text('Start quiz');
      await tester.ensureVisible(start.first);
      await _settle(tester, 6);
      await tester.tap(start.first);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await _settle(tester, 30);
      await _shot(tester, '09-quiz-question$suffix');

      router.go('/insights');
      await _settle(tester, 40);
      await _shot(tester, '10-insights$suffix');

      router.go('/import');
      await _settle(tester, 30);
      await _shot(tester, '11-import$suffix');

      unawaited(router.push('/import/notes'));
      await _settle(tester, 30);
      await _shot(tester, '12-notes-import$suffix');

      router.go('/settings');
      await _settle(tester, 30);
      await _shot(tester, '13-settings$suffix');
      await tester.pumpWidget(const SizedBox());
      await _settle(tester, 4);
      debugDisableShadows = true;
    });
  }
}
