import 'package:flutter/foundation.dart';

/// The kinds of news, by the ids backend/lib/feed.js uses.
const newsCategories = {
  'polity': 'Government',
  'courts': 'Courts',
  'laws': 'Laws and Bills',
  'economy': 'Economy',
  'world': 'World',
  'environment': 'Environment',
  'science': 'Science and tech',
  'schemes': 'Schemes',
  'society': 'Society',
  'security': 'Defence and security',
};

typedef NewsSource = ({String name, Uri? url});

/// Two things from a story that belong together, for the check after it.
typedef NewsPair = ({String term, String meaning});

/// One story: what happened, why it matters, and where it came from.
@immutable
class NewsCard {
  final String id;
  final String headline;
  final String what;
  final String why;
  final String category;
  final List<String> articles;
  final List<NewsSource> sources;

  /// Approved at the desk with the card. Empty where there is nothing to match.
  final List<NewsPair> pairs;
  final DateTime day;
  final int publishedAt;

  const NewsCard._({
    required this.id,
    required this.headline,
    required this.what,
    required this.why,
    required this.category,
    required this.articles,
    required this.sources,
    required this.pairs,
    required this.day,
    required this.publishedAt,
  });

  String get categoryLabel => newsCategories[category] ?? 'News';

  /// Null for a card that is not whole: one bad card must not empty the page.
  static NewsCard? parse(String id, Map<String, dynamic> j) {
    String text(String k) => j[k] is String ? (j[k] as String).trim() : '';
    final day = DateTime.tryParse(text('date'));
    final at = j['publishedAt'];
    if (text('headline').isEmpty || text('what').isEmpty) return null;
    if (day == null || at is! num) return null;
    final pairs = <NewsPair>[
      if (j['pairs'] case final List<dynamic> list)
        for (final p in list.whereType<Map<dynamic, dynamic>>())
          if ((p['term'], p['meaning']) case (
            final String term,
            final String meaning,
          ) when term.isNotEmpty && meaning.isNotEmpty)
            (term: term, meaning: meaning),
    ];
    return NewsCard._(
      id: id,
      headline: text('headline'),
      what: text('what'),
      why: text('why'),
      category: text('category'),
      articles: j['articles'] is List
          ? (j['articles'] as List).whereType<String>().toList()
          : const [],
      sources: [
        if (j['sources'] case final List<dynamic> list)
          for (final s in list.whereType<Map<dynamic, dynamic>>())
            if (s['name'] case final String name when name.isNotEmpty)
              (name: name, url: _web(s['url'])),
      ],
      pairs: pairs.length < 2 ? const [] : pairs.take(4).toList(),
      day: day,
      publishedAt: at.toInt(),
    );
  }

  static Uri? _web(Object? raw) {
    final uri = raw is String ? Uri.tryParse(raw) : null;
    return uri != null && uri.isScheme('https') && uri.host.isNotEmpty
        ? uri
        : null;
  }
}
