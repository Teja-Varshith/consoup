import 'package:flutter/foundation.dart';

/// A date as it is stored: the reader's own calendar day.
String dayKey(DateTime d) =>
    '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

/// The day before [d], by the calendar rather than by 24 hours.
String dayBefore(DateTime d) => dayKey(DateTime(d.year, d.month, d.day - 1));

/// What the reader has done in quizzes.
@immutable
class QuizProgress {
  /// Ids of questions ever answered.
  final Set<String> seen;

  /// Ids answered wrong and not yet answered right since.
  final Set<String> mistakes;

  /// The day of the latest quiz started, with its questions and the choices
  /// made so far.
  final String dailyDay;
  final List<String> dailyIds;
  final List<int> dailyPicks;

  /// The day the streak last grew.
  final String lastDay;
  final int streakToLast;
  final int bestStreak;

  /// Best mock score in marks, by the paper's number of questions.
  final Map<int, double> mockBest;

  const QuizProgress({
    this.seen = const {},
    this.mistakes = const {},
    this.dailyDay = '',
    this.dailyIds = const [],
    this.dailyPicks = const [],
    this.lastDay = '',
    this.streakToLast = 0,
    this.bestStreak = 0,
    this.mockBest = const {},
  });

  /// Days in a row as of [today]. Yesterday's streak still stands until today
  /// ends.
  int streak(DateTime today) =>
      lastDay == dayKey(today) || lastDay == dayBefore(today)
      ? streakToLast
      : 0;

  bool doneOn(DateTime day) => lastDay == dayKey(day);

  QuizProgress answered(String id, {required bool right}) => copyWith(
    seen: {...seen, id},
    mistakes: right ? ({...mistakes}..remove(id)) : {...mistakes, id},
  );

  /// The daily quiz of [day] was finished. Counted once, and never for a day
  /// before one already counted, which a moved clock could offer.
  QuizProgress completed(DateTime day) {
    if (dayKey(day).compareTo(lastDay) <= 0) return this;
    final run = lastDay == dayBefore(day) ? streakToLast + 1 : 1;
    return copyWith(
      lastDay: dayKey(day),
      streakToLast: run,
      bestStreak: run > bestStreak ? run : bestStreak,
    );
  }

  QuizProgress copyWith({
    Set<String>? seen,
    Set<String>? mistakes,
    String? dailyDay,
    List<String>? dailyIds,
    List<int>? dailyPicks,
    String? lastDay,
    int? streakToLast,
    int? bestStreak,
    Map<int, double>? mockBest,
  }) => QuizProgress(
    seen: seen ?? this.seen,
    mistakes: mistakes ?? this.mistakes,
    dailyDay: dailyDay ?? this.dailyDay,
    dailyIds: dailyIds ?? this.dailyIds,
    dailyPicks: dailyPicks ?? this.dailyPicks,
    lastDay: lastDay ?? this.lastDay,
    streakToLast: streakToLast ?? this.streakToLast,
    bestStreak: bestStreak ?? this.bestStreak,
    mockBest: mockBest ?? this.mockBest,
  );

  Map<String, dynamic> toJson() => {
    'seen': seen.toList(),
    'mistakes': mistakes.toList(),
    'dailyDay': dailyDay,
    'dailyIds': dailyIds,
    'dailyPicks': dailyPicks,
    'lastDay': lastDay,
    'streak': streakToLast,
    'bestStreak': bestStreak,
    'mockBest': {for (final e in mockBest.entries) '${e.key}': e.value},
  };

  /// A field of the wrong shape is ignored rather than thrown over.
  factory QuizProgress.fromJson(Map<String, dynamic> j) {
    List<String> strings(Object? v) =>
        v is List ? v.whereType<String>().toList() : const [];
    String text(Object? v) => v is String ? v : '';
    int number(Object? v) => v is num ? v.toInt() : 0;
    final picks = j['dailyPicks'];
    final mock = j['mockBest'];
    return QuizProgress(
      seen: strings(j['seen']).toSet(),
      mistakes: strings(j['mistakes']).toSet(),
      dailyDay: text(j['dailyDay']),
      dailyIds: strings(j['dailyIds']),
      dailyPicks: picks is List
          ? picks.whereType<num>().map((n) => n.toInt()).toList()
          : const [],
      lastDay: text(j['lastDay']),
      streakToLast: number(j['streak']),
      bestStreak: number(j['bestStreak']),
      mockBest: {
        if (mock is Map)
          for (final e in mock.entries)
            if (int.tryParse('${e.key}') case final size?)
              if (e.value case final num score) size: score.toDouble(),
      },
    );
  }
}
