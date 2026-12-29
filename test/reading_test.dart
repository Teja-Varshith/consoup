import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:indian_constitution/articles/model/article.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/reading/clauses.dart';
import 'package:indian_constitution/search/search.dart';

void main() {
  final articles =
      (json.decode(File('assets/constitution.json').readAsStringSync()) as List)
          .cast<Map<String, dynamic>>()
          .map(Article.fromJson)
          .toList();
  Article article(String n) => articles.firstWhere((a) => a.number == n);
  String squash(String s) => s.replaceAll(RegExp(r'\s+'), '');

  test('laying out never changes the words of any article', () {
    for (final a in articles) {
      final joined = layOut(
        a.text,
      ).map((c) => '${c.marker ?? ''}${c.text}').join();
      expect(squash(joined), squash(a.text), reason: 'article ${a.number}');
    }
  });

  test('article 19 splits into its clauses', () {
    final top = layOut(
      article('19').text,
    ).where((c) => c.depth == 0 && c.marker != null).map((c) => c.marker);
    expect(top, ['(1)', '(2)', '(3)', '(4)', '(5)', '(6)']);
  });

  test('references inside a sentence do not start a clause', () {
    expect(
      layOut('Nothing in sub-clause (a) of clause (1) applies.').length,
      1,
    );
  });

  test('the 107th Amendment is in the text', () {
    expect(article('81').text, contains('eight hundred and fifteen'));
    expect(article('334A').text, contains('first delimitation exercise'));
  });

  final docs = [
    for (final a in articles)
      SearchDoc(
        ref: LibraryRef.article(a.number),
        number: a.number,
        title: a.title,
        body: a.text,
        path: '',
      ),
  ];
  for (final (query, first) in [
    ('21a', '21A'),
    ('Article 21 A', '21A'),
    ('art 370', '370'),
    ('right to education', '21A'),
    ('equality before law', '14'),
    ('habeas corpus', '32'),
    ('ucc', '44'),
  ]) {
    test('search "$query" finds article $first first', () {
      expect(search(docs, query).first.doc.number, first);
    });
  }

  test('search ignores nonsense and blanks', () {
    expect(search(docs, '   '), isEmpty);
    expect(search(docs, 'zzqqx'), isEmpty);
  });
}
