import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/about/view/about_screen.dart';
import 'package:indian_constitution/amendments/view/amendment_screen.dart';
import 'package:indian_constitution/articles/model/constitution_part.dart';
import 'package:indian_constitution/articles/view/article_screen.dart';
import 'package:indian_constitution/articles/view/part_articles_screen.dart';
import 'package:indian_constitution/auth/view/login_screen.dart';
import 'package:indian_constitution/auth/view/splash_screen.dart';
import 'package:indian_constitution/bills/model/bill.dart';
import 'package:indian_constitution/bills/view/bill_screen.dart';
import 'package:indian_constitution/bills/view/bills_screen.dart';
import 'package:indian_constitution/home_screen.dart';
import 'package:indian_constitution/library/view/saved_screen.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/quiz/view/lesson_screen.dart';
import 'package:indian_constitution/quiz/view/lessons_screen.dart';
import 'package:indian_constitution/quiz/view/mistakes_screen.dart';
import 'package:indian_constitution/quiz/view/mock_screen.dart';
import 'package:indian_constitution/quiz/view/quiz_screen.dart';
import 'package:indian_constitution/quiz/view/quiz_session_screen.dart';
import 'package:indian_constitution/schedules/view/schedule_screen.dart';
import 'package:indian_constitution/search/view/search_screen.dart';
import 'package:indian_constitution/shared/analytics.dart';
import 'package:indian_constitution/today/view/today_screen.dart';

class AppRoute {
  AppRoute._();

  static const splash = '/splash';
  static const login = '/login';
  static const home = '/';

  /// The articles of one Part, addressed by its roman numeral — `/part/IVA`.
  static const part = '/part/:numeral';

  static String partPath(String numeral) => '/part/$numeral';

  /// One article, addressed by its number — `/article/21A`.
  static const article = '/article/:number';

  static String articlePath(String number) => '/article/$number';

  /// One Schedule, addressed by its number — `/schedule/7`.
  static const schedule = '/schedule/:number';

  static String schedulePath(int number) => '/schedule/$number';

  /// One amendment, addressed by its number — `/amendment/86`.
  static const amendment = '/amendment/:number';

  static String amendmentPath(int number) => '/amendment/$number';

  /// What the app is, what it is not, and the official sources for its text.
  static const about = '/about';

  /// Everything bookmarked or read, across articles, amendments and schedules.
  static const saved = '/saved';

  static const search = '/search';

  /// Current affairs.
  static const today = '/today';

  /// Bills before Parliament, and one of them by its key.
  static const bills = '/bills';
  static const bill = '/bill/:key';

  static String billPath(String key) => '/bill/$key';

  /// Quizzes: the list of them, and each kind.
  static const quiz = '/quiz';
  static const quizDaily = '/quiz/daily';
  static const quizLessons = '/quiz/lessons';
  static const lesson = '/quiz/lesson/:id';
  static String lessonPath(String id) => '/quiz/lesson/$id';
  static const quizTopic = '/quiz/topic/:id';

  static String quizTopicPath(String id) => '/quiz/topic/$id';

  static const quizMistakes = '/quiz/mistakes';
  static const quizMistakesPractice = '/quiz/mistakes/practise';
  static const quizMock = '/quiz/mock/:size';

  static String quizMockPath(int size) => '/quiz/mock/$size';

  /// Every path the router can actually serve.
  ///
  /// Home banners carry their destination as a string authored in the
  /// Firebase console, so the carousel checks against this before navigating
  /// rather than dropping the user on go_router's error page. Add new routes
  /// here as they land.
  ///
  /// Exact matches only, so [part] is deliberately absent: it takes a numeral,
  /// and a banner cannot be linked to "some Part". Give banners a concrete
  /// entry here if they ever need to open one.
  static const known = <String>{
    splash,
    login,
    home,
    today,
    search,
    bills,
    saved,
    about,
    quiz,
    quizDaily,
  };
}

/// One router for the whole app lifetime.
///
/// The previous setup swapped between two separate [GoRouter] instances when
/// auth changed, which rebuilt the entire [MaterialApp] — destroying the
/// navigator and the ScaffoldMessenger mid-transition, so any snackbar raised
/// on sign-in was thrown away. A single router with a redirect guard keeps the
/// app shell alive and makes the auth gate declarative.
final routerProvider = Provider<GoRouter>((ref) {
  // GoRouter re-runs `redirect` whenever this notifies.
  final refreshSignal = ValueNotifier<int>(0);
  ref.onDispose(refreshSignal.dispose);

  ref.listen(authStateProvider, (previous, next) => refreshSignal.value++);

  // Not for its value — listening is simply what starts it and holds it open.
  // The per-session housekeeping it does (analytics properties, the one-time
  // progress migration) has to run whoever the reader turns out to be, and the
  // splash screen cannot be trusted to trigger it: when Firebase restores a
  // session quickly the redirect below leaves the splash before it ever builds.
  ref.listen(sessionProvider, (previous, next) {});

  return GoRouter(
    initialLocation: AppRoute.splash,
    refreshListenable: refreshSignal,
    debugLogDiagnostics: kDebugMode,
    // Screen views for every route, without a line in any screen.
    observers: [Analytics.observer()],
    routes: [
      GoRoute(
        name: 'splash',
        path: AppRoute.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        name: 'login',
        path: AppRoute.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        name: 'home',
        path: AppRoute.home,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        name: 'part',
        path: AppRoute.part,
        // Resolved here rather than passed as an object, so the path is a real
        // address: it survives a deep link and a process death, where an extra
        // would not.
        builder: (context, state) => PartArticlesScreen(
          part: ConstitutionPart.byNumeral(
            state.pathParameters['numeral'] ?? '',
          ),
        ),
      ),
      GoRoute(
        name: 'article',
        path: AppRoute.article,
        builder: (context, state) =>
            ArticleScreen(number: state.pathParameters['number'] ?? ''),
      ),
      GoRoute(
        name: 'schedule',
        path: AppRoute.schedule,
        // A number that is not one resolves to 0, which no Schedule has, so the
        // screen shows "there is no schedule by that number" — the right answer
        // for a hand-typed link, and better than go_router's error page.
        builder: (context, state) => ScheduleScreen(
          number: int.tryParse(state.pathParameters['number'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        name: 'today',
        path: AppRoute.today,
        builder: (context, state) => const TodayScreen(),
      ),
      GoRoute(
        name: 'search',
        path: AppRoute.search,
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        name: 'bills',
        path: AppRoute.bills,
        builder: (context, state) => const BillsScreen(),
      ),
      GoRoute(
        name: 'bill',
        path: AppRoute.bill,
        // Always opened from the list, which already holds the whole record.
        redirect: (context, state) =>
            state.extra is Bill ? null : AppRoute.bills,
        builder: (context, state) => BillScreen(bill: state.extra! as Bill),
      ),
      GoRoute(
        name: 'saved',
        path: AppRoute.saved,
        builder: (context, state) => const SavedScreen(),
      ),
      GoRoute(
        name: 'about',
        path: AppRoute.about,
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        name: 'quiz',
        path: AppRoute.quiz,
        builder: (context, state) => const QuizScreen(),
      ),
      GoRoute(
        name: 'quiz-daily',
        path: AppRoute.quizDaily,
        builder: (context, state) =>
            const QuizSessionScreen(mode: QuizMode.daily),
      ),
      GoRoute(
        name: 'quiz-lessons',
        path: AppRoute.quizLessons,
        builder: (context, state) => const LessonsScreen(),
      ),
      GoRoute(
        name: 'lesson',
        path: AppRoute.lesson,
        builder: (context, state) =>
            LessonScreen(topic: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        name: 'quiz-topic',
        path: AppRoute.quizTopic,
        builder: (context, state) => QuizSessionScreen(
          mode: QuizMode.topic,
          topic: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        name: 'quiz-mistakes',
        path: AppRoute.quizMistakes,
        builder: (context, state) => const MistakesScreen(),
      ),
      GoRoute(
        name: 'quiz-mistakes-practice',
        path: AppRoute.quizMistakesPractice,
        builder: (context, state) =>
            const QuizSessionScreen(mode: QuizMode.mistakes),
      ),
      GoRoute(
        name: 'quiz-mock',
        path: AppRoute.quizMock,
        builder: (context, state) => MockScreen(
          size: int.tryParse(state.pathParameters['size'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        name: 'amendment',
        path: AppRoute.amendment,
        builder: (context, state) => AmendmentScreen(
          number: int.tryParse(state.pathParameters['number'] ?? '') ?? 0,
        ),
      ),
    ],
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final location = state.matchedLocation;

      // Firebase has not reported yet — hold on the splash rather than
      // assuming signed out and flashing the login screen at someone who
      // already has a session.
      if (auth.isLoading && !auth.hasValue) {
        return location == AppRoute.splash ? null : AppRoute.splash;
      }

      // A stream error is treated as no session; main.dart surfaces the error.
      final user = auth.value;

      // No session at all — a genuine first launch. The login screen is where
      // the reader chooses between an account and carrying on as a guest, and
      // it is the only time they are asked: choosing "guest" opens a real
      // anonymous session that persists, so on every later launch there *is* a
      // user here and this branch is not taken again.
      if (user == null) {
        return location == AppRoute.login ? null : AppRoute.login;
      }

      // There is a session, so neither of the screens that exist to obtain one
      // is still reachable. A guest counts: "continue as a guest" opens a real
      // anonymous session, and the reader is done here either way.
      //
      // This deliberately has no exception for guests staying on the login
      // screen to upgrade. It had one, and that exception caught the very
      // reader it was written to help: tapping "continue as a guest" makes you
      // a guest, so the rule that let a guest remain then held them on the
      // screen they had just dismissed — the session opened, the snackbar
      // fired, and nothing moved. Upgrading happens through `requireAccount`,
      // which asks over whatever the reader is already looking at and never
      // navigates here at all.
      if (location == AppRoute.splash || location == AppRoute.login) {
        return AppRoute.home;
      }

      return null;
    },
  );
});
