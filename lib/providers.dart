import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_advanced_drawer/flutter_advanced_drawer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/amendments/model/amendment.dart';
import 'package:indian_constitution/amendments/repository/amendment_repository.dart';
import 'package:indian_constitution/articles/model/article.dart';
import 'package:indian_constitution/articles/model/article_progress.dart';
import 'package:indian_constitution/articles/model/constitution_part.dart';
import 'package:indian_constitution/articles/repository/article_progress_repository.dart';
import 'package:indian_constitution/articles/repository/article_repository.dart';
import 'package:indian_constitution/auth/controller/auth_controller.dart';
import 'package:indian_constitution/auth/controller/auth_status.dart';
import 'package:indian_constitution/auth/repository/auth_repository.dart';
import 'package:indian_constitution/home/model/constitution_section.dart';
import 'package:indian_constitution/home/model/home_banner.dart';
import 'package:indian_constitution/home/repository/banner_repository.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/main.dart';
import 'package:indian_constitution/schedules/model/schedule.dart';
import 'package:indian_constitution/schedules/repository/schedule_repository.dart';
import 'package:indian_constitution/shared/analytics.dart';
import 'package:indian_constitution/user_model.dart';

/// What the current sign-in / sign-out *operation* is doing.
final authControllerProvider = NotifierProvider<AuthController, AuthStatus>(
  AuthController.new,
);

/// The single source of truth for identity. Everything that needs to know
/// whether someone is signed in — the router above all — reads this.
///
/// Its [AsyncValue] carries a meaningful third case: `loading` means Firebase
/// has not yet restored the persisted session. That is *not* the same as
/// signed out, and conflating the two is what caused the login screen to flash
/// on every cold start.
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// The signed-in user as an app model, or null. Null while auth is still
/// resolving too — screens behind the auth gate never see that state.
final currentUserProvider = Provider<UserModel?>((ref) {
  final user = ref.watch(authStateProvider).value;
  return user == null ? null : UserModel.fromFirebaseUser(user);
});

/// The housekeeping that has to happen once a session exists, whoever it is.
///
/// Deliberately does *not* create a session. Opening one is a choice the reader
/// makes on the login screen — Google, or carry on as a guest — and making it
/// happen silently here would take that choice away. What this does is react to
/// one existing: it re-runs on every auth change, so it covers a restored
/// session, a fresh guest, and a guest who has just upgraded, without any of
/// those paths having to remember to call it.
///
/// Kept alive by [routerProvider] rather than by a screen, because the splash
/// is redirected away from before it builds whenever Firebase restores a
/// session quickly — which is the common case, and would mean this never ran.
///
/// Never throws: both steps swallow their own failures, because neither is
/// worth stopping a reader who is already through the door.
final sessionProvider = FutureProvider<void>((ref) async {
  final user = await ref.watch(authStateProvider.future);
  if (user == null) return;

  // Splits every later metric by guest vs signed-in. Set on every session
  // rather than only at sign-in, so it is never missing from a cohort.
  await ref
      .read(analyticsProvider)
      .setAccountType(isAnonymous: user.isAnonymous);

  await _migrateProgressOnce(ref, user.uid);
});

/// Uids whose reading progress has already been moved to its new home.
///
/// Auth emits on token refresh as well as on sign-in, and the migration is a
/// read plus a conditional write — cheap, but not free, and not worth repeating
/// for the life of the process. Deliberately not persisted: the cost of
/// re-running it after a restart is one cached read that finds nothing.
final _migratedProgressUids = <String>{};

Future<void> _migrateProgressOnce(Ref ref, String uid) {
  if (!_migratedProgressUids.add(uid)) return Future<void>.value();
  return ref.read(articleProgressRepositoryProvider).migrate(uid);
}

/// Home carousel content, live from Firestore.
///
/// Resolves to [HomeBanner.defaults] whenever Firestore has nothing to give —
/// still loading, offline, rules rejecting the read, or an empty collection.
/// The carousel therefore has no loading or error state of its own.
final homeBannersProvider = Provider<List<HomeBanner>>((ref) {
  final banners = ref.watch(homeBannersStreamProvider).value ?? const [];
  return banners.isEmpty ? HomeBanner.defaults : banners;
});

final homeBannersStreamProvider = StreamProvider<List<HomeBanner>>((ref) {
  return ref.watch(bannerRepositoryProvider).watchBanners();
});

/// The whole text of the Constitution, read from the bundled asset.
///
/// Loaded once and kept: half a megabyte of JSON is not worth parsing again
/// every time a Part is opened, and it is the same text for the life of the
/// app. Deliberately not `autoDispose` for that reason.
final articlesProvider = FutureProvider<List<Article>>((ref) {
  return ref.watch(articleRepositoryProvider).loadAll();
});

/// The twelve Schedules, read from the bundled asset.
///
/// Kept for the life of the app for the same reason [articlesProvider] is: it
/// is the same text every time, and re-parsing it on every visit to the section
/// buys nothing.
final schedulesProvider = FutureProvider<List<Schedule>>((ref) {
  return ref.watch(scheduleRepositoryProvider).loadAll();
});

/// Every amendment, oldest first, read from the bundled asset.
final amendmentsProvider = FutureProvider<List<Amendment>>((ref) {
  return ref.watch(amendmentRepositoryProvider).loadAll();
});

/// Which amendments touched each article, keyed by article number.
///
/// Inverted once here rather than by each article screen scanning all
/// eighty-six amendments as it opens. The map is small — a few hundred entries
/// of a handful of numbers each — and it is the same for every reader, so it is
/// built on first use and kept.
///
/// This is the cross-link that makes the corpus a web rather than four lists:
/// the article screen can say what changed it, and the amendment screen already
/// knows what it changed.
final amendmentsByArticleProvider = Provider<Map<String, List<Amendment>>>((
  ref,
) {
  final all = ref.watch(amendmentsProvider).value;
  if (all == null) return const {};

  final index = <String, List<Amendment>>{};
  for (final amendment in all) {
    for (final article in amendment.articlesAffected) {
      index.putIfAbsent(article, () => []).add(amendment);
    }
  }
  return index;
});

/// The amendments that changed one article, oldest first.
final amendmentsForArticleProvider = Provider.family<List<Amendment>, String>((
  ref,
  number,
) {
  return ref.watch(amendmentsByArticleProvider)[number] ?? const [];
});

/// The articles of one Part, addressed by its roman numeral.
///
/// Resolves to an empty list for a numeral that is not a Part, which the screen
/// shows as "no such Part" — the same answer a hand-typed link deserves.
final partArticlesProvider = FutureProvider.family<List<Article>, String>((
  ref,
  numeral,
) async {
  final part = ConstitutionPart.byNumeral(numeral);
  if (part == null) return const [];

  final all = await ref.watch(articlesProvider.future);
  return ref.watch(articleRepositoryProvider).forPart(part, all);
});

/// An article and the Part it sits in — everything the article screen needs to
/// name itself. Null when the text has no article by that number.
typedef ArticleInPart = ({Article article, ConstitutionPart? part});

final articleViewProvider = FutureProvider.family<ArticleInPart?, String>((
  ref,
  number,
) async {
  final all = await ref.watch(articlesProvider.future);
  final repository = ref.watch(articleRepositoryProvider);

  final article = repository.find(number, all);
  if (article == null) return null;

  return (article: article, part: repository.partOf(number, all));
});

/// The articles either side of one, *within its own Part*.
///
/// Null at either end rather than carrying on into the next Part: a Part is the
/// unit you sit down to read, and running off the end of one into the opening
/// article of another is a jump, not a step. Crossing Parts is what the stepper
/// on the Part screen is for.
typedef ArticleNeighbours = ({Article? previous, Article? next});

final articleNeighboursProvider = Provider.family<ArticleNeighbours, String>((
  ref,
  number,
) {
  const none = (previous: null, next: null);

  final all = ref.watch(articlesProvider).value;
  if (all == null) return none;

  final repository = ref.watch(articleRepositoryProvider);
  final part = repository.partOf(number, all);
  if (part == null) return none;

  final within = repository.forPart(part, all);
  final index = within.indexWhere((article) => article.number == number);
  if (index < 0) return none;

  return (
    previous: index > 0 ? within[index - 1] : null,
    next: index < within.length - 1 ? within[index + 1] : null,
  );
});

/// What the reader has bookmarked and finished, live from Firestore.
///
/// Resolves to empty progress while the first snapshot is in flight and if the
/// read fails, so nothing that draws a bar or a bookmark has a loading state of
/// its own. See [ArticleProgressRepository] for why this is not a local box.
final articleProgressProvider = Provider<ArticleProgress>((ref) {
  return ref.watch(articleProgressStreamProvider).value ??
      const ArticleProgress();
});

final articleProgressStreamProvider = StreamProvider<ArticleProgress>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  // There is always a session — a reader who has not signed in still has an
  // anonymous one, opened by [sessionProvider]. So this is the moment before
  // the first session is established, not a reader without an account.
  if (uid == null) return Stream.value(const ArticleProgress());

  return ref.watch(articleProgressRepositoryProvider).watch(uid);
});

/// Marks an article kept or finished.
///
/// Toggling reads the current state rather than taking it from the caller, so a
/// screen never has to hold a copy of what it is about to change.
class ArticleProgressController {
  final Ref _ref;

  const ArticleProgressController(this._ref);

  Future<void> toggleBookmark(String number) =>
      toggleBookmarkOf(LibraryRef.article(number));

  Future<void> toggleRead(String number) =>
      toggleReadOf(LibraryRef.article(number));

  /// Bookmarks or un-bookmarks anything in the library — an article, an
  /// amendment or a schedule — by its stored key. See [LibraryRef] for why
  /// articles are stored bare and the others prefixed.
  Future<void> toggleBookmarkOf(LibraryRef item) {
    final key = item.key;
    final on = !_ref.read(articleProgressProvider).isBookmarked(key);
    // Only the turning-on is measured: unmarking is a correction, and counting
    // it would drift the rate downward in a way nobody could act on.
    if (on) _ref.read(analyticsProvider).bookmarked(item);
    return _write(
      (uid, repository) => repository.setBookmarked(uid, key, on: on),
    );
  }

  Future<void> toggleReadOf(LibraryRef item) {
    final key = item.key;
    final on = !_ref.read(articleProgressProvider).isRead(key);
    if (on) _ref.read(analyticsProvider).markedRead(item);
    return _write((uid, repository) => repository.setRead(uid, key, on: on));
  }

  Future<void> _write(
    Future<void> Function(String uid, ArticleProgressRepository repository)
    write,
  ) async {
    final uid = _ref.read(currentUserProvider)?.uid;
    if (uid == null) return;

    try {
      // Offline is not a failure: Firestore queues the write and sends it when
      // there is a signal, and the local cache has already moved the screen.
      // This future simply does not complete until then.
      await write(uid, _ref.read(articleProgressRepositoryProvider));
    } catch (error) {
      // A rejected write is the one that matters, and it is nearly always the
      // security rule missing — see [ArticleProgressRepository]. Firestore
      // rolls the local cache back when the server refuses, so the mark flicks
      // on and straight off again; without this the reason for that never
      // reaches anyone, because nothing awaits these calls.
      debugPrint('Progress write failed: $error');
      showSnackbar(
        'Not saved',
        'That mark could not be saved to your account.',
        ContentType.failure,
      );
    }
  }
}

final articleProgressControllerProvider = Provider<ArticleProgressController>((
  ref,
) {
  return ArticleProgressController(ref);
});

/// How much of each Part has been read, keyed by roman numeral.
///
/// Counted here, once, rather than by each of the twenty-six tiles asking: they
/// all draw from the one list of articles that is already in memory, so this is
/// index arithmetic and not twenty-six passes over the text.
final partProgressProvider = Provider<Map<String, PartProgress>>((ref) {
  final all = ref.watch(articlesProvider).value;
  if (all == null) return const {};

  final read = ref.watch(articleProgressProvider).read;
  final repository = ref.watch(articleRepositoryProvider);

  return {
    for (final part in ConstitutionPart.all)
      part.numeral: _count(repository.forPart(part, all), read),
  };
});

PartProgress _count(List<Article> articles, Set<String> read) {
  var done = 0;
  for (final article in articles) {
    if (read.contains(article.number)) done++;
  }
  return PartProgress(read: done, total: articles.length);
}

/// The whole Constitution's worth, for the top of the Parts list.
final overallProgressProvider = Provider<PartProgress>((ref) {
  final parts = ref.watch(partProgressProvider).values;

  var read = 0;
  var total = 0;
  for (final part in parts) {
    read += part.read;
    total += part.total;
  }
  return PartProgress(read: read, total: total);
});

/// The home shell's slide-out menu.

/// The home shell's slide-out menu.
///
/// Lives in a provider because the button that opens it sits inside the banner
/// carousel, several layers below the `AdvancedDrawer` that owns the menu —
/// handing the controller down through the home list would thread it through
/// widgets that have no other reason to know the menu exists.
///
/// Deliberately not `autoDispose`: the home screen unmounting on sign-out must
/// not dispose a controller the carousel may still read in the same frame.
final drawerControllerProvider = Provider<AdvancedDrawerController>((ref) {
  final controller = AdvancedDrawerController();
  ref.onDispose(controller.dispose);
  return controller;
});

/// Which section the home screen is showing.
class SelectedSection extends Notifier<ConstitutionSection> {
  @override
  ConstitutionSection build() => ConstitutionSection.preamble;

  void select(ConstitutionSection section) {
    // Re-selecting the section already showing is a no-op, and logging it would
    // let a fidgety thumb on the dial inflate one section's numbers.
    if (section == state) return;
    state = section;
    ref.read(analyticsProvider).sectionOpened(section.name);
  }
}

/// Plain, not `autoDispose`, for the same reason [drawerControllerProvider] is:
/// once the bottom nav lands, leaving home for another destination and coming
/// back must return to the section that was being read, not silently reset it.
final selectedSectionProvider =
    NotifierProvider<SelectedSection, ConstitutionSection>(SelectedSection.new);
