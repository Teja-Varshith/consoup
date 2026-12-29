import 'package:flutter/foundation.dart';

/// One laid-out piece of an article: a clause, a sub-clause, a proviso.
@immutable
class Clause {
  /// '(1)', '(a)', '(ii)'. Null for running text.
  final String? marker;
  final String text;

  /// 0 for clauses, 1 for lettered sub-clauses, 2 for roman items.
  final int depth;

  /// 'Provided that', 'Explanation' and the like, set apart from the clause.
  final bool aside;

  const Clause(this.text, {this.marker, this.depth = 0, this.aside = false});

  @override
  String toString() => '${'  ' * depth}${marker ?? ''} $text'.trimRight();
}

final _spacedMarker = RegExp(r'\(\s*([0-9]{1,2}[A-Z]{0,2}|[a-z]{1,4})\s*\)');
final _whitespace = RegExp(r'\s+');

/// A marker only opens a new line after a stop, a dash, "and"/"or", or another
/// marker. Anywhere else it is a reference: "sub-clause (a) of clause (1)".
final _opensAfter = RegExp(r'(^|[.;:,—–\]]|[;,] (and|or)|\* \*)\s*$');
final _referenceBefore = RegExp(
  r'(clause|clauses|sub-clause|sub-clauses|paragraph|paragraphs|article|articles|item|items|entry|section|sub-section)[^.;:—]{0,60}$',
  caseSensitive: false,
);
final _aside = RegExp(
  r'(?<=[.:;,—] |^)(Provided (?:further |also )?that|Explanation(?: [IVX]+)?\s*\.?\s*—)',
);

const _romans = {
  'i', 'ii', 'iii', 'iv', 'v', 'vi', 'vii', 'viii', 'ix', 'x', 'xi', 'xii', //
  'xiii', 'xiv', 'xv', 'xvi',
};

/// Splits the run-on text of an article into the clauses it is made of.
///
/// The corpus stores each article as the PDF gave it: one paragraph, broken
/// only where a page ended. Nothing is added, dropped or reordered here; joined
/// back together the pieces are the same words (a test holds it to that).
List<Clause> layOut(String raw) {
  final text = raw
      .replaceAll(_whitespace, ' ')
      .replaceAllMapped(_spacedMarker, (m) => '(${m[1]})')
      .trim();
  if (text.isEmpty) return const [];

  final cuts = <({int at, String? marker, int end})>[];
  String? lastLetter;
  for (final m in _spacedMarker.allMatches(text)) {
    final before = text.substring(0, m.start);
    final label = m[1]!;
    final follows = cuts.isNotEmpty && cuts.last.end == m.start;
    if (!follows && !_opensAfter.hasMatch(before)) continue;
    // "clause (1), (2)" ends in a comma too, but is still a reference.
    if (!follows &&
        before.trimRight().endsWith(',') &&
        _referenceBefore.hasMatch(before)) {
      continue;
    }
    if (RegExp(r'^[a-z]+$').hasMatch(label)) lastLetter = label;
    cuts.add((at: m.start, marker: label, end: m.end));
  }
  for (final m in _aside.allMatches(text)) {
    cuts.add((at: m.start, marker: null, end: m.start));
  }
  cuts.sort((a, b) => a.at.compareTo(b.at));

  final out = <Clause>[];
  if (cuts.isEmpty || cuts.first.at > 0) {
    final lead = text
        .substring(0, cuts.isEmpty ? text.length : cuts.first.at)
        .trim();
    if (lead.isNotEmpty) out.add(Clause(lead));
  }
  lastLetter = null;
  var parent = 0;
  for (var i = 0; i < cuts.length; i++) {
    final cut = cuts[i];
    final end = i + 1 < cuts.length ? cuts[i + 1].at : text.length;
    final body = text.substring(cut.end, end).trim();
    final label = cut.marker;
    if (label == null) {
      out.add(Clause(body, depth: parent, aside: true));
      lastLetter = null;
      continue;
    }
    final int depth;
    if (RegExp(r'^[0-9]').hasMatch(label)) {
      depth = 0;
      lastLetter = null;
    } else {
      // (i) after (h) is the ninth letter; otherwise it is roman one.
      final ninth = label == 'i' && lastLetter == 'h';
      final tail = {'v': 'u', 'x': 'w'}[label];
      final roman =
          _romans.contains(label) &&
          !ninth &&
          !(tail != null && lastLetter == tail);
      depth = roman ? 2 : 1;
      if (!roman) lastLetter = label;
    }
    parent = depth;
    out.add(Clause(body, marker: '($label)', depth: depth));
  }
  return out;
}
