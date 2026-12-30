import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_constitution/today/model/news_card.dart';
import 'package:indian_constitution/today/repository/news_repository.dart';
import 'package:indian_constitution/today/view/lesson_screen.dart';
import 'package:indian_constitution/today/view/today_screen.dart';

import 'support/harness.dart';

NewsCard _card(
  String headline,
  String category, {
  List<Map<String, String>> pairs = const [],
}) => NewsCard.parse(headline, {
  'pairs': pairs,
  'headline': headline,
  'what':
      'Sample text for layout. It says what happened in two or three short '
      'sentences, about as long as a real card would be. This is not news.',
  'why': 'Sample text on why it matters, in a sentence or two.',
  'category': category,
  'articles': ['21', '14'],
  'sources': [
    {'name': 'Sample paper', 'url': 'https://example.com/a'},
    {'name': 'Unsafe link', 'url': 'javascript:alert(1)'},
  ],
  'date': '2026-12-29',
  'publishedAt': 1,
})!;

void main() {
  setUpAll(loadFonts);
  final cards = [
    _card('A sample headline about a court ruling', 'courts'),
    _card('A sample headline about a new scheme', 'schemes'),
  ];

  test('a card that is not whole is dropped, and only web links are kept', () {
    expect(NewsCard.parse('x', {'headline': 'Only this'}), isNull);
    expect(cards.first.sources.map((s) => s.url?.host), ['example.com', null]);
  });

  testWidgets('moves between stories and filters them', (tester) async {
    await pumpScreen(
      tester,
      const TodayScreen(),
      overrides: [newsProvider.overrideWith((ref) => Stream.value(cards))],
    );
    expect(find.text('1 of 2'), findsOneWidget);
    await shot(tester, 'today');
    await tester.tap(find.byTooltip('Next story'));
    await settle(tester);
    expect(find.text(cards[1].headline), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Courts'));
    await settle(tester);
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text(cards[0].headline), findsOneWidget);
    await tester.tap(find.text('Read Article 21'));
    await settle(tester);
    expect(find.text('route:/article/21'), findsOneWidget);
  });

  testWidgets('a swipe goes to the next story', (tester) async {
    await pumpScreen(
      tester,
      const TodayScreen(),
      overrides: [newsProvider.overrideWith((ref) => Stream.value(cards))],
    );
    await tester.fling(find.byType(PageView), const Offset(0, -500), 1500);
    await settle(tester);
    expect(find.text('2 of 2'), findsOneWidget);
  });

  testWidgets('survives a small phone with large text, and no news', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final list in [cards, <NewsCard>[]]) {
      await tester.pumpWidget(const SizedBox());
      await pumpScreen(
        tester,
        const TodayScreen(),
        overrides: [newsProvider.overrideWith((ref) => Stream.value(list))],
        width: 320,
        height: 600,
      );
      expect(tester.takeException(), isNull);
    }
    expect(find.textContaining('No stories yet'), findsOneWidget);
  });

  testWidgets('a lesson reads a story, matches it and counts', (tester) async {
    const pairs = [
      {'term': 'First term', 'meaning': 'The first sample meaning'},
      {'term': 'Second term', 'meaning': 'The second sample meaning'},
    ];
    final card = _card('A sample story with a check', 'courts', pairs: pairs);
    await pumpScreen(
      tester,
      LessonScreen(from: card.id),
      overrides: [
        newsProvider.overrideWith((ref) => Stream.value([cards.first, card])),
      ],
    );
    expect(find.text('Story 1 of 1'), findsOneWidget);
    await shot(tester, 'lesson_read');
    await tester.tap(find.text('Next'));
    await settle(tester);

    FilledButton confirm() =>
        tester.widget(find.widgetWithText(FilledButton, 'Confirm'));
    expect(confirm().onPressed, isNull);
    for (final p in pairs) {
      await tester.tap(find.text(p['term']!));
      await tester.tap(find.text(p['meaning']!));
      await settle(tester);
    }
    await shot(tester, 'lesson_match');
    await tester.tap(find.text('Confirm'));
    await settle(tester);
    expect(find.text('You matched 2 of 2.'), findsOneWidget);
    await shot(tester, 'lesson_answer');
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Lesson done'), findsOneWidget);
  });

  testWidgets(
    'a lesson fits a small phone with large text, and can be given up',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final card = _card(
        'A sample story with a longer check',
        'courts',
        pairs: [
          for (var i = 1; i <= 4; i++)
            {
              'term': 'Sample term number $i',
              'meaning': 'A sample meaning long enough to wrap, number $i',
            },
        ],
      );
      await pumpScreen(
        tester,
        LessonScreen(from: card.id),
        overrides: [
          newsProvider.overrideWith((ref) => Stream.value([card])),
        ],
        width: 320,
        height: 600,
      );
      await tester.tap(find.text('Next'));
      await settle(tester);
      await tester.ensureVisible(find.text('I don’t know'));
      await tester.tap(find.text('I don’t know'));
      await settle(tester);
      expect(find.text('You matched 0 of 4.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
