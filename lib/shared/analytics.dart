import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/library/model/library_ref.dart';

/// What people actually do in the app.
///
/// **Why this exists at all.** The plan for ConSoup is to earn a daily habit
/// before it earns money, and "build for engagement first" is not a strategy
/// without a way to see whether engagement is happening. The questions this has
/// to be able to answer are narrow and specific: do people come back the next
/// day, does anyone finish an article, and does the daily loop — once it lands —
/// actually pull anyone into the text.
///
/// **Why a wrapper and not `FirebaseAnalytics.instance` at the call site.**
/// Event names are a schema. Typo one of them at a call site and the event does
/// not fail — it quietly becomes a second, near-identical funnel that nobody
/// notices for a month. Naming them once, here, makes the schema reviewable in
/// one screen, and keeps Firebase's constraints (≤40 chars, no `firebase_`,
/// `google_` or `ga_` prefix) in one place.
///
/// Every method is fire-and-forget and swallows its own failures. Nothing the
/// user is doing should ever fail because a measurement did.
class Analytics {
  final FirebaseAnalytics _analytics;

  const Analytics(this._analytics);

  /// Automatic screen-view tracking, attached to the router.
  static FirebaseAnalyticsObserver observer() =>
      FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance);

  /// Splits every metric by whether the reader has signed in.
  ///
  /// The one number that decides whether the guest-session change was right:
  /// if guests read as much as signed-in users, the old login wall was pure
  /// loss. Set on every session rather than only at sign-in, so it is never
  /// missing from a cohort.
  Future<void> setAccountType({required bool isAnonymous}) => _run(
    () => _analytics.setUserProperty(
      name: 'account_type',
      value: isAnonymous ? 'guest' : 'google',
    ),
  );

  /// An article was opened. Paired with [articleRead] this gives the
  /// open-to-finish rate, which is the honest measure of whether the reader is
  /// working — a thousand opens and no finishes is a search result, not a read.
  Future<void> articleOpened(String number) =>
      _log('article_opened', {'article': number});

  /// Marked read. Deliberately only logged when it is turned *on*: unmarking is
  /// a correction, and counting it would make the finish rate drift downward
  /// for no reason anyone would act on.
  Future<void> articleRead(String number) =>
      _log('article_read', {'article': number});

  Future<void> articleBookmarked(String number) =>
      _log('article_bookmarked', {'article': number});

  /// A bookmark on anything in the library. Articles keep the event name they
  /// have always had, so the funnel reads continuously across this change;
  /// amendments and schedules get their own, named the same way.
  Future<void> bookmarked(LibraryRef item) => item.kind == LibraryKind.article
      ? articleBookmarked(item.id)
      : _log('${item.kind.name}_bookmarked', {item.kind.name: item.id});

  /// A read-mark on anything in the library, on the same terms as [bookmarked].
  Future<void> markedRead(LibraryRef item) => item.kind == LibraryKind.article
      ? articleRead(item.id)
      : _log('${item.kind.name}_read', {item.kind.name: item.id});

  /// Which of the home sections people actually use. This is what decides
  /// whether the Schedules and Amendments earned the dataset work, whether
  /// Judgements is worth bringing back, and later whether the daily feed
  /// deserves to become the landing surface.
  Future<void> sectionOpened(String section) =>
      _log('section_opened', {'section': section});

  /// A quiz was taken to the end. [mode] is daily, topic, mistakes or a mock.
  Future<void> quizFinished(String mode, int score, int total) =>
      _log('quiz_finished', {'mode': mode, 'score': score, 'total': total});

  /// A guest signed in with Google. [upgraded] is false in the rare case where
  /// the Google account already existed and the guest's library was left
  /// behind — worth watching, because if it is common the upgrade prompt is
  /// reaching the wrong people.
  Future<void> guestUpgraded({required bool upgraded}) =>
      _log('guest_upgraded', {'kept_progress': upgraded ? 1 : 0});

  Future<void> _log(String name, [Map<String, Object> parameters = const {}]) =>
      _run(() => _analytics.logEvent(name: name, parameters: parameters));

  Future<void> _run(Future<void> Function() call) async {
    // Debug builds would otherwise pollute production funnels with whatever is
    // being clicked through during development.
    if (kDebugMode) return;
    try {
      await call();
    } catch (error) {
      debugPrint('Analytics call failed: $error');
    }
  }
}

final analyticsProvider = Provider<Analytics>((ref) {
  return Analytics(FirebaseAnalytics.instance);
});
