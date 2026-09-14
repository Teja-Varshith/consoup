import 'package:flutter/foundation.dart';

/// One division inside a Schedule.
///
/// The twelve Schedules are wildly different documents — a table of States,
/// five Parts of emoluments, three Lists of legislative entries, a bare list of
/// twenty-two languages — but they all reduce to headed groups of numbered
/// items, so they all get this one shape. The alternative was twelve renderers.
///
/// [heading] is empty for a Schedule with no internal divisions, which is most
/// of them; the screen simply omits the header in that case.
@immutable
class ScheduleSection {
  final String heading;

  /// The items, each already carrying its own number — "1. Defence of India…",
  /// "12. Rajasthan — The territories specified in…". The number is kept in the
  /// text rather than split out because the Schedules do not number
  /// consistently: Arabic in the Seventh, Roman in the Third, and gaps
  /// wherever an amendment omitted an entry without renumbering the rest.
  final List<String> entries;

  const ScheduleSection({required this.heading, required this.entries});

  factory ScheduleSection.fromJson(Map<String, dynamic> json) {
    return ScheduleSection(
      heading: (json['heading'] as String? ?? '').trim(),
      entries: (json['entries'] as List<dynamic>? ?? const [])
          .map((e) => '$e'.trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false),
    );
  }
}

/// One of the twelve Schedules.
@immutable
class Schedule {
  /// 1 to 12.
  final int number;

  /// 'Seventh Schedule'.
  final String name;

  /// What it is about — 'Union List, State List and Concurrent List'.
  final String title;

  /// The articles printed under the Schedule's heading as its authority:
  /// "[Articles 1 and 4]" becomes `['1', '4']`.
  ///
  /// This is what lets a reader move between Article 246 and the Seventh
  /// Schedule in either direction, which is the whole reason the Schedules are
  /// worth having in the app rather than as a PDF someone downloads once.
  final List<String> articles;

  final List<ScheduleSection> sections;

  const Schedule({
    required this.number,
    required this.name,
    required this.title,
    required this.articles,
    required this.sections,
  });

  factory Schedule.fromJson(Map<String, dynamic> json) {
    return Schedule(
      number: (json['number'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String? ?? '').trim(),
      title: (json['title'] as String? ?? '').trim(),
      articles: (json['articles'] as List<dynamic>? ?? const [])
          .map((a) => '$a'.trim())
          .where((a) => a.isNotEmpty)
          .toList(growable: false),
      sections: (json['sections'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(ScheduleSection.fromJson)
          .toList(growable: false),
    );
  }

  int get entryCount =>
      sections.fold(0, (total, section) => total + section.entries.length);

  /// 'First', 'Seventh' — the name without the word "Schedule" after it, for
  /// places that already say it.
  String get ordinal => name.replaceAll(RegExp(r'\s*Schedule\s*$'), '').trim();

  /// What the list shows under the title: how much is in here, and what it
  /// hangs off. Both are facts a reader uses to decide whether to open it.
  String get blurb {
    final items = entryCount == 1 ? '1 entry' : '$entryCount entries';
    if (articles.isEmpty) return items;
    final where = articles.length == 1
        ? 'Article ${articles.first}'
        : 'Articles ${articles.join(', ')}';
    return '$items · $where';
  }
}
