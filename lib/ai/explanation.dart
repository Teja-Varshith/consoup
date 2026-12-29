import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:indian_constitution/bills/model/bill.dart';
import 'package:indian_constitution/bills/repository/bill_repository.dart';

/// Bump together with `VERSION` in backend/lib/ids.js.
const summaryVersion = 'v1';

/// Where backend/ is deployed: `--dart-define=CONSOUP_API=https://…`.
/// Empty until then, and everything that needs it stays out of sight.
const _apiBase = String.fromEnvironment('CONSOUP_API');

enum ExplanationKind { article, bill, debate }

/// What is being explained: its id for the server, and where the answer lives.
@immutable
class ExplanationKey {
  final ExplanationKind kind;
  final String id;
  final String doc;

  const ExplanationKey.article(String number)
    : kind = ExplanationKind.article,
      id = number,
      doc = 'article-$number-$summaryVersion';

  ExplanationKey.bill(Bill bill)
    : kind = ExplanationKind.bill,
      id = bill.key,
      doc = 'bill-${bill.key}-${bill.textStage}-$summaryVersion';

  ExplanationKey.debate(Bill bill)
    : kind = ExplanationKind.debate,
      id = bill.key,
      doc = 'debate-${bill.key}-$summaryVersion';

  @override
  bool operator ==(Object other) => other is ExplanationKey && other.doc == doc;

  @override
  int get hashCode => doc.hashCode;
}

@immutable
class Explanation {
  final String summary;
  final Map<String, dynamic> _data;

  const Explanation._(this.summary, this._data);

  static Explanation? parse(Map<String, dynamic>? data) {
    final summary = data?['summary'];
    if (data == null || data['status'] != 'ready' || summary is! String) {
      return null;
    }
    return Explanation._(summary, data);
  }

  /// One that ships with the app. See scripts/bills_explained.py.
  factory Explanation.bundled(Map<String, dynamic> data) =>
      Explanation._(data['summary'] as String, data);

  /// An explanation held inside this one: the debate on a Bill.
  Explanation? part(String field) => _data[field] is Map<String, dynamic>
      ? Explanation.bundled(_data[field] as Map<String, dynamic>)
      : null;

  String text(String field) =>
      _data[field] is String ? _data[field] as String : '';

  List<String> list(String field) => _data[field] is List
      ? (_data[field] as List).whereType<String>().toList()
      : const [];
}

class ExplanationUnavailable implements Exception {
  final String message;
  const ExplanationUnavailable(this.message);
  @override
  String toString() => message;
}

/// The saved explanation if anybody has opened this before; otherwise the
/// server writes it once, saves it, and every later reader gets that copy.
class ExplanationRepository {
  final http.Client _client;
  final String base;

  const ExplanationRepository(this._client, {this.base = _apiBase});

  bool get isConnected => base.isNotEmpty;

  Future<Explanation> load(ExplanationKey key) async {
    final saved = await _saved(key);
    if (saved != null) return saved;

    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      throw const ExplanationUnavailable('Sign in or continue as a guest.');
    }
    for (var attempt = 0; attempt < 12; attempt++) {
      final response = await _client
          .post(
            Uri.parse('$base/api/explain'),
            headers: {
              'authorization': 'Bearer $token',
              'content-type': 'application/json',
            },
            body: jsonEncode({'kind': key.kind.name, 'id': key.id}),
          )
          .timeout(const Duration(seconds: 65));
      switch (response.statusCode) {
        case 200:
          final parsed = Explanation.parse(
            jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
          );
          if (parsed != null) return parsed;
          throw const ExplanationUnavailable('That did not come out right.');
        case 202:
          // Another reader opened it first and it is being written now.
          await Future<void>.delayed(const Duration(seconds: 4));
        case 422:
          throw const ExplanationUnavailable(
            'There is no readable text to summarise here.',
          );
        case 429:
          throw const ExplanationUnavailable(
            'Today’s limit for new summaries is reached. Try tomorrow.',
          );
        default:
          throw const ExplanationUnavailable(
            'It could not be written just now.',
          );
      }
    }
    throw const ExplanationUnavailable('This is taking too long.');
  }

  Future<Explanation?> _saved(ExplanationKey key) async {
    final doc = FirebaseFirestore.instance.collection('summaries').doc(key.doc);
    // A finished summary never changes, so a copy on the phone is as good.
    try {
      final local = await doc.get(const GetOptions(source: Source.cache));
      final parsed = Explanation.parse(local.data());
      if (parsed != null) return parsed;
    } catch (_) {
      // Not on this phone yet.
    }
    try {
      final remote = await doc
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 10));
      return Explanation.parse(remote.data());
    } catch (error) {
      debugPrint('Saved summary not read: $error');
      return null;
    }
  }
}

final explanationRepositoryProvider = Provider<ExplanationRepository>(
  (ref) => ExplanationRepository(ref.watch(httpClientProvider)),
);

final explanationProvider = FutureProvider.autoDispose
    .family<Explanation, ExplanationKey>((ref, key) async {
      final result = await ref.watch(explanationRepositoryProvider).load(key);
      ref.keepAlive();
      return result;
    }, retry: (_, _) => null);
