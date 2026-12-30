import 'package:flutter/foundation.dart';

/// One article of the Constitution.
@immutable
class Article {
  /// As the Constitution numbers it, which is not always a number: '12', but
  /// also '21A', '239AA', '243ZG'.
  final String number;

  /// The marginal heading — 'Definitions', 'Equality before law'.
  final String title;

  /// The article itself.
  final String text;

  /// The same article with its terms of art spelled out, written once and
  /// stored alongside the text in `assets/constitution.json` under
  /// `simplified`.
  ///
  /// Null for any article that has not been given one yet, which is most of
  /// them at the moment — the screen says so rather than inventing one.
  ///
  /// Authored, not generated at read time: the plain reading of an article is
  /// the same words for every reader, so it is content and belongs with the
  /// content. Only the story is written per-request.
  final String? simplified;

  /// What the printed text does not say but a reader must know, such as that a
  /// court has struck some of its words down. Shown above the text.
  final String? note;

  /// True for an article that has been repealed or omitted by an amendment.
  ///
  /// The corpus carries these rather than skipping them, because a gap in the
  /// numbering is indistinguishable from a bug: a reader who goes looking for
  /// Article 31 and finds nothing between 30 and 31A cannot tell whether the
  /// app is broken or the article is gone. Most have no text left at all — the
  /// official document prints only the heading and the words "Omitted" — so the
  /// screen has to say what happened instead of rendering an empty page.
  final bool repealed;

  const Article({
    required this.number,
    required this.title,
    required this.text,
    this.simplified,
    this.note,
    this.repealed = false,
  });

  /// The bundled file stores the number as a JSON number where it is one and a
  /// string where it is not, and a few of the lettered ones carry stray spaces
  /// ('239 A A'). Both are normalised here so nothing downstream has to know.
  factory Article.fromJson(Map<String, dynamic> json) {
    final simplified = (json['simplified'] as String? ?? '').trim();

    return Article(
      number: '${json['article']}'.replaceAll(' ', ''),
      title: (json['title'] as String? ?? '').trim(),
      text: (json['description'] as String? ?? '').trim(),
      // Absent and empty mean the same thing to every reader of this, so they
      // are made to mean the same thing here.
      simplified: simplified.isEmpty ? null : simplified,
      note: json['note'] as String?,
      // Written only on the articles it applies to, so absent means in force.
      repealed: json['repealed'] as bool? ?? false,
    );
  }

  /// 'Article 21A'.
  String get label => 'Article $number';
}
