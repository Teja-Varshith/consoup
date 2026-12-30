import 'dart:math';

import 'package:flutter/foundation.dart';

/// Questions in a day's quiz.
const dailySize = 5;

/// Questions in one sitting of topic or mistakes practice.
const practiceSize = 10;

/// The two mock papers, by number of questions, with the time each allows.
const mockPapers = {25: Duration(minutes: 30), 100: Duration(minutes: 120)};

typedef QuizTopic = ({String id, String name});

/// One question, and where in the app's text its answer comes from.
@immutable
class Question {
  final String id;
  final String topic;
  final String question;
  final List<String> options;
  final int answer;

  /// 'A21A' an article, 'S7' a schedule, 'M42' an amendment.
  final String source;

  /// Words from that source.
  final String quote;

  const Question({
    required this.id,
    required this.topic,
    required this.question,
    required this.options,
    required this.answer,
    required this.source,
    required this.quote,
  });

  factory Question.fromJson(Map<String, dynamic> j) => Question(
    id: j['id'] as String,
    topic: j['topic'] as String,
    question: j['question'] as String,
    options: (j['options'] as List).cast<String>(),
    answer: j['answer'] as int,
    source: j['source'] as String,
    quote: j['quote'] as String,
  );

  /// The article or schedule number, or the amendment's.
  String get sourceNumber => source.substring(1);

  String get sourceLabel => switch (source[0]) {
    'S' => 'Schedule $sourceNumber',
    'M' => 'Amendment $sourceNumber',
    _ => sourceNumber == '0' ? 'the Preamble' : 'Article $sourceNumber',
  };
}

/// Every question, as scripts/build_quiz.py wrote them.
@immutable
class QuizBank {
  final List<QuizTopic> topics;
  final List<Question> questions;
  final Map<String, Question> byId;

  QuizBank(this.topics, this.questions)
    : byId = {for (final q in questions) q.id: q};

  factory QuizBank.fromJson(Map<String, dynamic> j) => QuizBank(
    [
      for (final t in (j['topics'] as List).cast<Map<String, dynamic>>())
        (id: t['id'] as String, name: t['name'] as String),
    ],
    [
      for (final q in (j['questions'] as List).cast<Map<String, dynamic>>())
        Question.fromJson(q),
    ],
  );

  List<Question> ofTopic(String id) => [
    for (final q in questions)
      if (q.topic == id) q,
  ];

  /// The same five for everyone on a given date, and no repeats until the
  /// whole bank has been round.
  List<Question> daily(DateTime date) {
    final n = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(2026)).inDays;
    return [
      for (var i = 0; i < dailySize; i++)
        questions[(n * dailySize + i) % questions.length],
    ];
  }

  /// A sitting on one topic: questions never tried come first.
  List<Question> practice(String topic, Set<String> seen, [Random? random]) {
    final all = ofTopic(topic)..shuffle(random);
    return [
      ...all.where((q) => !seen.contains(q.id)),
      ...all.where((q) => seen.contains(q.id)),
    ].take(practiceSize).toList();
  }

  List<Question> mock(int size, [Random? random]) =>
      ([...questions]..shuffle(random)).take(size).toList();
}
