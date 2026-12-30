import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/quiz/model/quiz.dart';
import 'package:indian_constitution/quiz/model/quiz_progress.dart';

/// The questions, bundled so a quiz needs no signal.
final quizBankProvider = FutureProvider<QuizBank>((ref) async {
  final raw = await rootBundle.loadString('assets/quiz.json');
  return QuizBank.fromJson(jsonDecode(raw) as Map<String, dynamic>);
});

/// The clock quizzes go by, so a test can choose the day.
final quizClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Kept beside reading progress, under its owner, for the same reasons: see
/// ArticleProgressRepository. Firestore's cache on the phone is what makes it
/// work offline, and the existing owner-only rule covers it.
class QuizRepository {
  final FirebaseFirestore _firestore;

  QuizRepository(this._firestore);

  DocumentReference<Map<String, dynamic>> _document(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('progress')
      .doc('quiz');

  Stream<QuizProgress> watch(String uid) => _document(
    uid,
  ).snapshots().map((s) => QuizProgress.fromJson(s.data() ?? const {}));

  Future<void> save(String uid, QuizProgress progress) => _document(uid).set(
    progress.toJson(),
    // Whole fields are replaced, including the mock map.
    SetOptions(mergeFields: progress.toJson().keys.toList()),
  );
}

final quizRepositoryProvider = Provider<QuizRepository>(
  (ref) => QuizRepository(FirebaseFirestore.instance),
);

final _savedQuizProvider = StreamProvider<QuizProgress>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  if (uid == null) return Stream.value(const QuizProgress());
  return ref.watch(quizRepositoryProvider).watch(uid);
}, retry: (_, _) => null);

/// Null until the saved progress has been read, so that nothing is written
/// over a streak that had not loaded yet.
class QuizProgressNotifier extends Notifier<QuizProgress?> {
  @override
  QuizProgress? build() {
    final saved = ref.watch(_savedQuizProvider);
    if (saved.hasError) {
      debugPrint('Quiz progress read failed: ${saved.error}');
      return const QuizProgress();
    }
    return saved.value;
  }

  /// Changes the progress here at once and saves it behind. Offline, the save
  /// waits in Firestore's queue, so it is not awaited.
  void change(QuizProgress Function(QuizProgress) edit) {
    final now = state;
    if (now == null) return;
    final next = edit(now);
    state = next;

    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    ref
        .read(quizRepositoryProvider)
        .save(uid, next)
        .catchError((Object e) => debugPrint('Quiz progress not saved: $e'));
  }
}

final quizProgressProvider =
    NotifierProvider<QuizProgressNotifier, QuizProgress?>(
      QuizProgressNotifier.new,
    );
