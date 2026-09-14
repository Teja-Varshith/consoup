import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/articles/model/article.dart';
import 'package:indian_constitution/articles/model/constitution_part.dart';

/// Reads the text of the Constitution out of the bundled asset.
///
/// Bundled rather than fetched: the articles are the one thing in this app that
/// cannot go stale between releases, and they have to be readable with no
/// signal. Firestore is for what changes — banners today, notes and highlights
/// later.
class ArticleRepository {
  /// A flat list, in the order the Constitution sets the articles out. The
  /// Preamble is in there too, as article '0'.
  static const assetPath = 'assets/constitution.json';

  Future<List<Article>> loadAll() async {
    final raw = await rootBundle.loadString(assetPath);
    final entries = json.decode(raw) as List<dynamic>;

    return entries
        .cast<Map<String, dynamic>>()
        .map(Article.fromJson)
        .toList(growable: false);
  }

  /// The articles of one Part.
  ///
  /// Taken as a slice: the file is in document order and the Parts are
  /// contiguous, so a Part runs from its own first article up to the article
  /// before the next Part begins.
  ///
  /// Sliced from the *starts* rather than between each Part's first and last
  /// article, which is the obvious way and the brittle one. A Part's last
  /// article is not always in the file — 242 was repealed out of Part VIII, and
  /// 342A was added to Part XVI after this file was made — and looking for one
  /// that is not there would lose the whole Part. Every Part's *first* article
  /// is present, and always will be, since that is what makes it a Part.
  List<Article> forPart(ConstitutionPart part, List<Article> all) {
    final parts = ConstitutionPart.all;
    final index = parts.indexOf(part);
    if (index < 0) return const [];

    final start = _indexOf(part.firstArticle, all);
    if (start < 0) return const [];

    // The last Part runs to the end of the file.
    var end = all.length;
    for (var next = index + 1; next < parts.length; next++) {
      final at = _indexOf(parts[next].firstArticle, all);
      if (at > start) {
        end = at;
        break;
      }
    }

    return all.sublist(start, end);
  }

  /// One article by its number, or null if the text has no such article.
  Article? find(String number, List<Article> all) {
    final index = _indexOf(number, all);
    return index < 0 ? null : all[index];
  }

  /// Which Part an article falls in — the last Part that begins at or before
  /// it, since the Parts run end to end.
  ConstitutionPart? partOf(String number, List<Article> all) {
    final index = _indexOf(number, all);
    if (index < 0) return null;

    ConstitutionPart? found;
    for (final part in ConstitutionPart.all) {
      final at = _indexOf(part.firstArticle, all);
      if (at < 0) continue;
      if (at > index) break;
      found = part;
    }
    return found;
  }

  int _indexOf(String number, List<Article> all) =>
      all.indexWhere((article) => article.number == number);
}

final articleRepositoryProvider = Provider<ArticleRepository>((ref) {
  return ArticleRepository();
});
