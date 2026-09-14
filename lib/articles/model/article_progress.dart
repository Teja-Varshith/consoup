import 'package:flutter/foundation.dart';

/// What the reader has done with the articles: kept, and finished.
///
/// Held by article number, which is the Constitution's own identifier and
/// stable for the life of the text — an article can be repealed but never
/// renumbered, so a bookmark cannot come to point at something else.
///
/// **In memory only, for now.** This is where per-reader storage goes, and it
/// has to be per-reader: progress belongs to the signed-in account, so it wants
/// a Firestore collection under the user's id rather than a device-local box
/// that strands someone's reading on an old phone. Everything that needs it
/// already reads it through one provider, so that is a change of one class.
@immutable
class ArticleProgress {
  final Set<String> bookmarked;
  final Set<String> read;

  const ArticleProgress({this.bookmarked = const {}, this.read = const {}});

  bool isBookmarked(String number) => bookmarked.contains(number);

  bool isRead(String number) => read.contains(number);

  ArticleProgress copyWith({Set<String>? bookmarked, Set<String>? read}) {
    return ArticleProgress(
      bookmarked: bookmarked ?? this.bookmarked,
      read: read ?? this.read,
    );
  }
}

/// How much of something has been read — a Part, or the whole Constitution.
@immutable
class PartProgress {
  final int read;
  final int total;

  const PartProgress({required this.read, required this.total});

  static const none = PartProgress(read: 0, total: 0);

  /// 0 to 1, and 0 rather than a division by zero for a Part with nothing in
  /// it — Part VII, whose articles were repealed away.
  double get fraction => total == 0 ? 0 : read / total;

  bool get isStarted => read > 0;

  bool get isFinished => total > 0 && read >= total;
}
