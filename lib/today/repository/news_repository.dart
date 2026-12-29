import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/bills/repository/bill_repository.dart';
import 'package:indian_constitution/today/model/news_card.dart';

/// Must not pass the limit in firestore.rules.
const _limit = 60;

List<NewsCard> _sorted(Iterable<NewsCard?> cards) =>
    cards.nonNulls.toList()
      ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

/// The newest approved cards, newest first. Firestore keeps the last ones it
/// saw on the phone, so they open with no signal.
final newsProvider = StreamProvider<List<NewsCard>>((ref) async* {
  // The practice desk (`npm run desk`) saves here instead of to Firestore.
  if (kIsWeb && kDebugMode) {
    try {
      final response = await ref
          .watch(httpClientProvider)
          .get(Uri.base.resolve('/dev/cards.json'));
      if (response.statusCode == 200) {
        final all = jsonDecode(utf8.decode(response.bodyBytes));
        final cards = _sorted([
          for (final MapEntry(:key, :value)
              in (all as Map<String, dynamic>).entries)
            NewsCard.parse(key, value as Map<String, dynamic>),
        ]);
        if (cards.isNotEmpty) {
          yield cards;
          return;
        }
      }
    } catch (_) {
      // No practice cards: carry on to the real ones.
    }
  }
  yield* FirebaseFirestore.instance
      .collection('cards')
      .orderBy('publishedAt', descending: true)
      .limit(_limit)
      .snapshots()
      .map((s) => _sorted(s.docs.map((d) => NewsCard.parse(d.id, d.data()))));
}, retry: (_, _) => null);
