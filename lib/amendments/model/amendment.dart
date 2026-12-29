import 'package:flutter/foundation.dart';

/// What an amendment did to one article.
@immutable
class AmendmentChange {
  final String article;

  /// 'inserted', 'substituted', 'omitted', or 'amended' where the footnote did
  /// not say which. Taken from the official text's own wording rather than
  /// inferred — "Ins. by", "Subs. by", "omitted by".
  final String action;

  const AmendmentChange({required this.article, required this.action});

  factory AmendmentChange.fromJson(Map<String, dynamic> json) {
    return AmendmentChange(
      article: '${json['article']}'.trim(),
      action: (json['action'] as String? ?? 'amended').trim(),
    );
  }
}

/// One amendment to the Constitution.
@immutable
class Amendment {
  /// 1 to 107.
  final int number;

  final int year;

  /// 'The Constitution (Eighty-sixth Amendment) Act, 2002'.
  final String name;

  /// When it came into force, ISO-8601. Often well after the year it was
  /// passed — the 86th was enacted in 2002 and commenced in 2010 — which is
  /// exactly why both are kept.
  final String? effective;

  /// A sentence assembled from what the footnotes state: "Inserted articles
  /// 21A, 51A. Substituted article 45."
  ///
  /// Deliberately factual rather than descriptive. Calling the 86th "Right to
  /// Education" is editorial, and nothing in the official text says it; that
  /// phrasing can be authored later without this having to be unpicked first.
  final String summary;

  /// What it is known for, in a few words: 'Right to education'. Written by
  /// ConSoup, not taken from the Act; see `scripts/amendment_titles.json`.
  final String title;

  /// One plain sentence on what it did, also ours.
  final String gist;

  final List<String> articlesAffected;
  final List<AmendmentChange> changes;

  const Amendment({
    required this.number,
    required this.year,
    required this.name,
    required this.effective,
    required this.summary,
    required this.title,
    required this.gist,
    required this.articlesAffected,
    required this.changes,
  });

  factory Amendment.fromJson(Map<String, dynamic> json) {
    return Amendment(
      number: (json['number'] as num?)?.toInt() ?? 0,
      year: (json['year'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String? ?? '').trim(),
      effective: (json['effective'] as String?)?.trim(),
      summary: (json['summary'] as String? ?? '').trim(),
      title: (json['title'] as String? ?? '').trim(),
      gist: (json['gist'] as String? ?? '').trim(),
      articlesAffected: (json['articlesAffected'] as List<dynamic>? ?? const [])
          .map((a) => '$a'.trim())
          .where((a) => a.isNotEmpty)
          .toList(growable: false),
      changes: (json['changes'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(AmendmentChange.fromJson)
          .toList(growable: false),
    );
  }

  /// '1st', '42nd', '106th'.
  String get ordinal {
    if (number % 100 >= 11 && number % 100 <= 13) return '${number}th';
    return switch (number % 10) {
      1 => '${number}st',
      2 => '${number}nd',
      3 => '${number}rd',
      _ => '${number}th',
    };
  }

  /// 'Came into force 1 April 2010', or null where the date is unknown or
  /// carries no information the year has not already given.
  String? get commencement {
    final raw = effective;
    if (raw == null || raw.isEmpty) return null;

    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return null;

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return 'Came into force '
        '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  /// How many articles it touched, for the list.
  String get reach {
    final count = articlesAffected.length;
    if (count == 0) return 'No articles recorded';
    return count == 1 ? '1 article' : '$count articles';
  }
}
