import 'package:flutter/foundation.dart';

/// The kinds of thing a reader can bookmark or mark as read.
enum LibraryKind {
  article('Article', 'Articles'),
  amendment('Amendment', 'Amendments'),
  schedule('Schedule', 'Schedules');

  final String label;
  final String plural;

  const LibraryKind(this.label, this.plural);
}

/// A pointer to one bookmarkable thing, and the string it is stored under.
///
/// **Why articles keep their bare number.** Reading progress has always been
/// stored as a list of article numbers — "21A", "368". Giving articles a prefix
/// now would orphan every bookmark and read-mark already saved, and would
/// quietly zero the Part progress bars, which count by matching those bare
/// numbers. So articles stay as they were, and only the kinds added later carry
/// a prefix: `amendment:86`, `schedule:7`.
///
/// The prefixes cannot collide with an article: article numbers are digits and
/// capital letters, and never contain a colon.
@immutable
class LibraryRef {
  final LibraryKind kind;

  /// The article number, amendment number or schedule number, as a string.
  final String id;

  const LibraryRef(this.kind, this.id);

  const LibraryRef.article(String number) : this(LibraryKind.article, number);

  factory LibraryRef.amendment(int number) =>
      LibraryRef(LibraryKind.amendment, '$number');

  factory LibraryRef.schedule(int number) =>
      LibraryRef(LibraryKind.schedule, '$number');

  static const _amendmentPrefix = 'amendment:';
  static const _schedulePrefix = 'schedule:';

  /// What goes into the stored lists.
  String get key => switch (kind) {
    LibraryKind.article => id,
    LibraryKind.amendment => '$_amendmentPrefix$id',
    LibraryKind.schedule => '$_schedulePrefix$id',
  };

  /// The inverse of [key]. Anything without a known prefix is an article,
  /// which is exactly how every entry saved before this existed reads back.
  factory LibraryRef.parse(String key) {
    if (key.startsWith(_amendmentPrefix)) {
      return LibraryRef(
        LibraryKind.amendment,
        key.substring(_amendmentPrefix.length),
      );
    }
    if (key.startsWith(_schedulePrefix)) {
      return LibraryRef(
        LibraryKind.schedule,
        key.substring(_schedulePrefix.length),
      );
    }
    return LibraryRef(LibraryKind.article, key);
  }

  @override
  bool operator ==(Object other) =>
      other is LibraryRef && other.kind == kind && other.id == id;

  @override
  int get hashCode => Object.hash(kind, id);

  @override
  String toString() => key;
}
