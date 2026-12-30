import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:indian_constitution/quiz/model/quiz.dart';
import 'package:indian_constitution/quiz/model/quiz_progress.dart';
import 'package:indian_constitution/quiz/repository/quiz_repository.dart';
import 'package:indian_constitution/quiz/view/lesson_screen.dart';
import 'package:indian_constitution/quiz/view/lessons_screen.dart';
import 'package:indian_constitution/quiz/view/mistakes_screen.dart';
import 'package:indian_constitution/quiz/view/mock_screen.dart';
import 'package:indian_constitution/quiz/view/question_view.dart';
import 'package:indian_constitution/quiz/view/quiz_screen.dart';
import 'package:indian_constitution/quiz/view/quiz_session_screen.dart';

import 'support/harness.dart';

final _bank = QuizBank.fromJson(
  jsonDecode(File('assets/quiz.json').readAsStringSync())
      as Map<String, dynamic>,
);
final _today = DateTime(2026, 12, 30, 10);

class _Held extends QuizProgressNotifier {
  final QuizProgress start;
  _Held(this.start);
  @override
  QuizProgress build() => start;
}

var _now = _today;

final _clock = quizClockProvider.overrideWithValue(() => _now);

Future<void> _answer(WidgetTester tester, Question q, {required bool right}) {
  final option = q.options[right ? q.answer : (q.answer + 1) % 4];
  return _tap(tester, find.text(option));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settle(tester);
}

void main() {
  setUpAll(loadFonts);
  setUp(() => _now = _today);

  test('the bank is whole', () {
    expect(_bank.questions.length, greaterThanOrEqualTo(300));
    expect(_bank.byId.length, _bank.questions.length);
    for (final q in _bank.questions) {
      expect(q.options.toSet(), hasLength(4), reason: q.question);
      expect(q.answer, inInclusiveRange(0, 3));
      expect(_bank.topics.map((t) => t.id), contains(q.topic));
    }
  });

  test('a day has five questions, the same all day, new the next', () {
    final a = _bank.daily(DateTime(2026, 12, 30, 0, 1));
    expect(a, _bank.daily(DateTime(2026, 12, 30, 23, 59)));
    expect(a.toSet(), hasLength(dailySize));
    expect(
      a.toSet().intersection(_bank.daily(DateTime(2026, 12, 31)).toSet()),
      isEmpty,
    );
    // Before the date the count starts from.
    expect(_bank.daily(DateTime(2025, 6)), hasLength(dailySize));
  });

  test('practice puts untried questions first', () {
    final rights = _bank.ofTopic('rights');
    final seen = {for (final q in rights.skip(3)) q.id};
    final sitting = _bank.practice('rights', seen, Random(1));
    expect(sitting, hasLength(practiceSize));
    expect(sitting.take(3).toSet(), rights.take(3).toSet());
  });

  test('a streak grows by days, breaks on a gap and counts a day once', () {
    var p = const QuizProgress().completed(DateTime(2026, 12, 30));
    p = p.completed(DateTime(2026, 12, 30));
    expect(p.streakToLast, 1);
    p = p.completed(DateTime(2026, 12, 31));
    p = p.completed(DateTime(2027));
    expect(p.streak(DateTime(2027)), 3);
    expect(p.streak(DateTime(2027, 1, 2)), 3, reason: 'today not over');
    expect(p.streak(DateTime(2027, 1, 3)), 0);
    // A clock moved back earns nothing.
    expect(p.completed(DateTime(2026, 12, 1)), same(p));
    p = p.completed(DateTime(2027, 1, 5));
    expect((p.streakToLast, p.bestStreak), (1, 3));
  });

  test('progress survives saving, and bad fields are ignored', () {
    final p = const QuizProgress(
      mockBest: {25: 12.5},
    ).answered('a', right: false).answered('b', right: true).completed(_today);
    final back = QuizProgress.fromJson(
      jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>,
    );
    expect(back.toJson(), p.toJson());
    expect(back.mistakes, {'a'});
    expect(back.answered('a', right: true).mistakes, isEmpty);
    expect(QuizProgress.fromJson({'seen': 4, 'streak': 'x'}).streakToLast, 0);
  });

  test('mock marking takes a third off for a wrong answer', () {
    expect(formatMarks(mockMarks(right: 10, wrong: 3)), '18');
    expect(formatMarks(mockMarks(right: 1, wrong: 1)), '1.33');
  });

  testWidgets('the daily quiz marks, records and ends on a share card', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const QuizSessionScreen(mode: QuizMode.daily),
      overrides: [_clock],
    );
    final five = _bank.daily(_today);
    await shot(tester, 'quiz_question');
    for (var i = 0; i < 5; i++) {
      await _answer(tester, five[i], right: i != 1);
      if (i == 1) await shot(tester, 'quiz_answered');
      await _tap(tester, find.text(i < 4 ? 'Next' : 'See result'));
    }
    expect(find.text('4 of 5'), findsOneWidget);
    expect(find.text('1 day streak'), findsOneWidget);
    await shot(tester, 'quiz_result');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a half done daily quiz carries on', (tester) async {
    final five = _bank.daily(_today);
    await pumpScreen(
      tester,
      const QuizSessionScreen(mode: QuizMode.daily),
      overrides: [
        _clock,
        quizProgressProvider.overrideWith(
          () => _Held(
            QuizProgress(
              dailyDay: dayKey(_today),
              dailyIds: [for (final q in five) q.id],
              dailyPicks: const [0, 1],
            ),
          ),
        ),
      ],
    );
    expect(find.text('Question 3 of 5'), findsOneWidget);
    expect(find.text(five[2].question), findsOneWidget);
  });

  testWidgets('the quiz list and mistakes list', (tester) async {
    final wrong = _bank.questions.first;
    final held = quizProgressProvider.overrideWith(
      () => _Held(
        QuizProgress(
          seen: {wrong.id},
          mistakes: {wrong.id, 'gone-from-the-bank'},
          lastDay: '2026-12-29',
          streakToLast: 6,
          bestStreak: 9,
        ),
      ),
    );
    await pumpScreen(tester, const QuizScreen(), overrides: [_clock, held]);
    expect(find.text('6 day streak · best 9'), findsOneWidget);
    await shot(tester, 'quiz_list');

    await tester.pumpWidget(const SizedBox());
    await pumpScreen(tester, const MistakesScreen(), overrides: [_clock, held]);
    expect(find.text(wrong.question), findsOneWidget);
    expect(find.text('Practise these'), findsOneWidget);
    await shot(tester, 'quiz_mistakes');
  });

  testWidgets('a mock test is marked when handed in', (tester) async {
    await pumpScreen(tester, const MockScreen(size: 25), overrides: [_clock]);
    expect(find.text('30:00'), findsOneWidget);
    final first = tester
        .widget<QuestionView>(find.byType(QuestionView))
        .question;
    await _answer(tester, first, right: true);
    expect(find.text('Source: ${first.sourceLabel}'), findsNothing);
    await shot(tester, 'quiz_mock');

    await tester.tap(find.text('1 of 25 answered'));
    await settle(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '3'));
    await settle(tester);
    expect(find.text('Question 3 of 25'), findsOneWidget);

    await tester.tap(find.text('Hand in'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Hand in').last);
    await settle(tester);
    expect(find.text('2 of 50 marks'), findsOneWidget);
    expect(find.text('1 right · 0 wrong · 24 left blank'), findsOneWidget);
  });

  testWidgets('a mock test hands itself in when time is up', (tester) async {
    await pumpScreen(tester, const MockScreen(size: 25), overrides: [_clock]);
    // With the question list open over the paper.
    await tester.tap(find.text('0 of 25 answered'));
    await settle(tester);
    _now = _today.add(const Duration(minutes: 31));
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text('0 of 50 marks'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets('quiz screens survive a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final five = _bank.daily(_today);
    final done = quizProgressProvider.overrideWith(
      () => _Held(
        QuizProgress(
          mistakes: {five.first.id},
          dailyDay: dayKey(_today),
          dailyIds: [for (final q in five) q.id],
          dailyPicks: const [0, 1, 2, 3, 0],
          lastDay: dayKey(_today),
          streakToLast: 100,
          bestStreak: 100,
          mockBest: const {100: 133.33},
        ),
      ),
    );
    for (final screen in <Widget>[
      const QuizScreen(),
      const MistakesScreen(),
      const QuizSessionScreen(mode: QuizMode.daily),
      const QuizSessionScreen(mode: QuizMode.topic, topic: 'institutions'),
      const MockScreen(size: 100),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pumpScreen(
        tester,
        screen,
        overrides: [_clock, done],
        width: 320,
        height: 600,
      );
      expect(tester.takeException(), isNull, reason: '$screen');
    }
  });

  testWidgets('a lesson reads a page, matches it and counts', (tester) async {
    final pages = _bank.lesson('rights');
    await pumpScreen(tester, const LessonScreen(topic: 'rights'));
    await shot(tester, 'lesson_read');
    for (final page in pages) {
      await tester.tap(find.text('Next'));
      await settle(tester);
      for (final pair in page.pairs) {
        await tester.tap(find.text(pair.term));
        await tester.tap(find.text(pair.meaning));
        await settle(tester);
      }
      await shot(tester, 'lesson_match');
      await tester.tap(find.text('Confirm'));
      await settle(tester);
      expect(find.text('You matched 3 of 3.'), findsOneWidget);
      await tester.tap(find.text('Next'));
      await settle(tester);
    }
    expect(find.text('You matched 9 of 9.'), findsOneWidget);
  });

  testWidgets('every lesson page fits a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final topic in _bank.topics) {
      expect(_bank.lesson(topic.id), hasLength(3), reason: topic.id);
    }
    await pumpScreen(
      tester,
      const LessonScreen(topic: 'rights'),
      width: 320,
      height: 600,
    );
    await tester.tap(find.text('Next'));
    await settle(tester);
    await tester.ensureVisible(find.text('I don’t know'));
    await tester.tap(find.text('I don’t know'));
    await settle(tester);
    expect(find.text('You matched 0 of 3.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the lessons list opens a lesson', (tester) async {
    await pumpScreen(tester, const LessonsScreen());
    await tester.tap(find.text('Fundamental Rights'));
    await settle(tester);
    expect(find.text('route:/quiz/lesson/rights'), findsOneWidget);
  });
}
