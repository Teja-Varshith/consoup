import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';

/// One thing that can be found.
@immutable
class SearchDoc {
  final LibraryRef ref;

  /// What it is known by: '21A', '86', '7'.
  final String number;
  final String title;
  final String body;
  final String path;
  final String _title;
  final String _body;

  SearchDoc({
    required this.ref,
    required this.number,
    required this.title,
    required this.body,
    required this.path,
  }) : _title = title.toLowerCase(),
       _body = body.toLowerCase();
}

@immutable
class SearchHit {
  final SearchDoc doc;

  /// The words around the first match in the body, or null when only the title
  /// matched.
  final String? excerpt;
  const SearchHit(this.doc, this.excerpt);
}

/// What people type, against what the Constitution calls it.
const _alsoKnownAs = <String, List<String>>{
  'rte': ['21A'],
  'right to education': ['21A'],
  'right to life': ['21'],
  'privacy': ['21'],
  'free speech': ['19'],
  'freedom of speech': ['19'],
  'emergency': ['352', '356', '360'],
  "president's rule": ['356'],
  'presidents rule': ['356'],
  'writs': ['32', '226'],
  'untouchability': ['17'],
  'uniform civil code': ['44'],
  'ucc': ['44'],
  'gst': ['246A', '279A'],
  'money bill': ['110'],
  'fundamental duties': ['51A'],
  'kashmir': ['370'],
  'cag': ['148'],
  'election commission': ['324'],
  'attorney general': ['76'],
  'finance commission': ['280'],
  'ordinance': ['123', '213'],
  'pardon': ['72', '161'],
  'arrest': ['22'],
  'child labour': ['24'],
  'reservation': ['15', '16'],
  'ews': ['15', '16'],
  'delimitation': ['82', '170'],
  "women's reservation": ['330A', '332A', '334A'],
};

final _prefix = RegExp(
  r'^(article|articles|art|art\.|amendment|schedule|sch|anuched|part)\s+',
);
final _ordinal = RegExp(r'^(\d+)(st|nd|rd|th)?(\s+(amendment|schedule))?$');

/// Ranked matches: an exact number first, then a known name, then the title,
/// then the text. Every word typed has to appear somewhere.
List<SearchHit> search(List<SearchDoc> docs, String query, {int limit = 60}) {
  final q = query.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  if (q.isEmpty) return const [];
  final kind = q.contains('amendment')
      ? LibraryKind.amendment
      : q.contains(RegExp(r'\bsch(edule)?\b'))
      ? LibraryKind.schedule
      : q.startsWith('art')
      ? LibraryKind.article
      : null;
  final bare = q.replaceFirst(_prefix, '');
  final number = (_ordinal.firstMatch(bare)?[1] ?? bare)
      .replaceAll(RegExp(r'[\s().-]'), '')
      .toUpperCase();
  final known = _alsoKnownAs[q] ?? const <String>[];
  final words = q.split(' ').where((w) => w.length > 1).toList();

  final scored = <(int, int, SearchHit)>[];
  for (var i = 0; i < docs.length; i++) {
    final doc = docs[i];
    var score = 0;
    if (doc.number == number) {
      score = kind == doc.ref.kind
          ? 1200
          : doc.ref.kind == LibraryKind.article
          ? 1000
          : 900;
    } else if (doc.ref.kind == LibraryKind.article &&
        known.contains(doc.number)) {
      score = 800 - known.indexOf(doc.number);
    } else if (doc._title.contains(q)) {
      score = doc._title.startsWith(q) ? 600 : 500;
    } else if (words.isNotEmpty && words.every(doc._title.contains)) {
      score = 400;
    } else if (q.length > 2 && doc._body.contains(q)) {
      score = 300;
    } else if (words.isNotEmpty &&
        words.every((w) => doc._title.contains(w) || doc._body.contains(w))) {
      score = 100;
    }
    if (score == 0) continue;
    scored.add((score, i, SearchHit(doc, _excerpt(doc, q, words))));
  }
  scored.sort((a, b) => a.$1 != b.$1 ? b.$1 - a.$1 : a.$2 - b.$2);
  return [for (final s in scored.take(limit)) s.$3];
}

String? _excerpt(SearchDoc doc, String q, List<String> words) {
  var at = doc._body.indexOf(q);
  if (at < 0) {
    for (final w in words) {
      if (w.length > 2) at = doc._body.indexOf(w);
      if (at >= 0) break;
    }
  }
  if (at < 0) return null;
  var start = at < 50 ? 0 : doc.body.indexOf(' ', at - 50) + 1;
  if (start > at) start = at;
  final end = (at + 130).clamp(0, doc.body.length);
  final cut = doc.body.substring(start, end).replaceAll(RegExp(r'\s+'), ' ');
  return '${start > 0 ? '…' : ''}${cut.trim()}${end < doc.body.length ? '…' : ''}';
}

/// Everything in the bundled text, ready to be searched offline.
final searchIndexProvider = Provider<List<SearchDoc>>((ref) {
  final articles = ref.watch(articlesProvider).value ?? const [];
  final amendments = ref.watch(amendmentsProvider).value ?? const [];
  final schedules = ref.watch(schedulesProvider).value ?? const [];
  return [
    for (final a in articles)
      SearchDoc(
        ref: LibraryRef.article(a.number),
        number: a.number,
        title: a.title,
        body: a.text,
        path: AppRoute.articlePath(a.number),
      ),
    for (final a in amendments)
      SearchDoc(
        ref: LibraryRef.amendment(a.number),
        number: '${a.number}',
        title: a.title,
        body: a.gist,
        path: AppRoute.amendmentPath(a.number),
      ),
    for (final s in schedules)
      SearchDoc(
        ref: LibraryRef.schedule(s.number),
        number: '${s.number}',
        title: s.title,
        body: s.sections
            .expand((x) => [x.heading, ...x.entries])
            .where((x) => x.isNotEmpty)
            .join(' '),
        path: AppRoute.schedulePath(s.number),
      ),
  ];
});
