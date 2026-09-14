import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/articles/model/article_progress.dart';

/// What the reader has bookmarked and finished, kept in Firestore.
///
/// **Why Firestore and not a local box.** The obvious objection is that reading
/// progress is small, private and wanted instantly, which sounds like a case for
/// `shared_preferences`. Three things settle it the other way here:
///
/// * **There is always a uid.** A reader who has never signed in still gets one:
///   the app establishes an anonymous Firebase session on first launch, and
///   signing in with Google later links to that same account rather than
///   replacing it. So progress always has somewhere to go, and the
///   anonymous-reader problem that makes local storage the easy answer
///   elsewhere does not arise here.
/// * **Firestore is already local.** Its cache is on by default on Android and
///   iOS: reads are served from disk when there is no signal, and writes are
///   queued and sent when there is. Offline is not a reason to add a second
///   store — it is what this one already does.
/// * **Progress that lives on one phone is progress you lose.** Someone who
///   reads half the Constitution and changes their handset should not start
///   again, and a local box cannot help with that without growing into a sync
///   layer, which is the thing we would be trying to avoid.
///
/// **Shape: one document per reader, not one per bookmark.** Every screen wants
/// the whole picture at once — the Parts list draws a bar on all twenty-six
/// tiles — and a document per bookmark would make that a query returning
/// hundreds of documents, billed per document, every time the list is opened.
/// One document is one read, then a cached stream, and the lists are two arrays
/// inside it. `arrayUnion` and `arrayRemove` keep a toggle from having to send
/// the whole document back, so two readers on two devices cannot clobber each
/// other's marks.
///
/// **Where it lives: under the owner, not beside them.** This used to be a
/// top-level `user_progress/{uid}` collection, which had no matching rule in
/// `firestore.rules` — so every write was rejected with permission-denied and
/// every bookmark silently rolled back. Filing it at
/// `users/{uid}/progress/state` puts it inside the existing
/// `users/{userId}/{subcollection=**}` owner-only rule instead. That fixes the
/// bug without a new rule, and every per-user collection added later — xp,
/// streaks, quiz history — inherits the same protection for free.
class ArticleProgressRepository {
  final FirebaseFirestore _firestore;

  ArticleProgressRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  static const usersPath = 'users';
  static const progressPath = 'progress';
  static const progressDocId = 'state';

  /// The pre-move location, kept only so [migrate] can drain it.
  static const legacyCollectionPath = 'user_progress';

  static const bookmarkedField = 'bookmarked';
  static const readField = 'read';

  DocumentReference<Map<String, dynamic>> _document(String uid) => _firestore
      .collection(usersPath)
      .doc(uid)
      .collection(progressPath)
      .doc(progressDocId);

  /// Live progress for one reader.
  ///
  /// Never emits an error: a failed read becomes empty progress, because a
  /// missing bookmark is not worth an error state over the top of the text.
  /// Nothing is lost by it either — the document is the truth and the next
  /// snapshot corrects the screen.
  Stream<ArticleProgress> watch(String uid) {
    return _document(uid)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data() ?? const <String, dynamic>{};
          return ArticleProgress(
            bookmarked: _numbersAt(data, bookmarkedField),
            read: _numbersAt(data, readField),
          );
        })
        .handleError((Object error) {
          debugPrint('Progress read failed: $error');
        });
  }

  Future<void> setBookmarked(String uid, String number, {required bool on}) =>
      _mark(uid, bookmarkedField, number, on: on);

  Future<void> setRead(String uid, String number, {required bool on}) =>
      _mark(uid, readField, number, on: on);

  /// Adds or removes one article number from one of the lists.
  ///
  /// `set` with `merge`, not `update`: a reader marking their first article has
  /// no document yet, and `update` would fail on that rather than create it.
  Future<void> _mark(
    String uid,
    String field,
    String number, {
    required bool on,
  }) {
    return _document(uid).set({
      field: on
          ? FieldValue.arrayUnion([number])
          : FieldValue.arrayRemove([number]),
    }, SetOptions(merge: true));
  }

  /// Moves marks from the old top-level `user_progress/{uid}` document, once.
  ///
  /// Writes to the old path were rejected by the rules, so for nearly every
  /// reader there is nothing there and this is one cheap cached read that finds
  /// an empty document. It matters for the few whose rules were widened by hand
  /// in the console at some point — without this their marks would simply
  /// vanish at the move.
  ///
  /// Best-effort by design: it merges rather than overwrites, so anything
  /// already at the new path wins, and it never throws. Losing a migration is
  /// an inconvenience; taking the app down on launch for one is not.
  Future<void> migrate(String uid) async {
    try {
      final legacy = await _firestore
          .collection(legacyCollectionPath)
          .doc(uid)
          .get();

      final data = legacy.data();
      if (data == null) return;

      final bookmarked = _numbersAt(data, bookmarkedField);
      final read = _numbersAt(data, readField);
      if (bookmarked.isEmpty && read.isEmpty) return;

      await _document(uid).set({
        if (bookmarked.isNotEmpty)
          bookmarkedField: FieldValue.arrayUnion(bookmarked.toList()),
        if (read.isNotEmpty) readField: FieldValue.arrayUnion(read.toList()),
      }, SetOptions(merge: true));

      // Left in place rather than deleted: the read above is served from cache
      // when offline, and deleting on the strength of a cached snapshot could
      // drop marks that were never actually carried over.
      debugPrint('Migrated progress for $uid to users/$uid/progress/state');
    } catch (error) {
      debugPrint('Progress migration skipped for $uid: $error');
    }
  }

  /// Anything in the document that is not a list of strings is ignored rather
  /// than thrown over — a hand-edited field in the console must not be able to
  /// take the screen down.
  Set<String> _numbersAt(Map<String, dynamic> data, String field) {
    final raw = data[field];
    if (raw is! List) return const {};
    return raw.whereType<String>().toSet();
  }
}

final articleProgressRepositoryProvider = Provider<ArticleProgressRepository>((
  ref,
) {
  return ArticleProgressRepository(firestore: FirebaseFirestore.instance);
});
