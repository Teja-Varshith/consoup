import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/articles/model/article.dart';

/// Writes the story that goes with an article — what it looks like in
/// somebody's life, and the one thing on the article screen that a model makes.
///
/// Only the story. The plain reading of an article is the same words for every
/// reader, so it is authored once and shipped as content — see
/// [Article.simplified]. A story is not: it is written for the person asking,
/// can be asked for again, and is worth a model's time in a way that restating
/// a fixed text a thousand identical times is not.
///
/// **Nothing is connected yet.** [UnconnectedStories] is what the provider hands
/// out and every call throws [StoryUnavailable], which the screen shows as an
/// invitation with the button held shut. Two things to settle before it is:
///
/// * **The call cannot be made from the app.** A key shipped in a Flutter build
///   is readable by anyone who unzips the APK, and a leaked one is billed to
///   whoever owns it. It belongs behind a Cloud Function — this project already
///   has Firebase, so `cloud_functions` and an `httpsCallable` is the short
///   path, with the key in the function's own config.
/// * **Keep what comes back.** Even asked per reader, a story is worth writing
///   to Firestore under the article: it gives a second reader something to open
///   instantly, gives everyone something to read offline, and turns a cost per
///   open into a cost per first open.
///
/// And whatever comes back is a model's writing about a constitutional
/// provision, sitting one swipe from the provision itself. The screen says so
/// where it is read; keep that.
abstract class ArticleStoryRepository {
  /// Whether a model is actually reachable. False keeps the screen honest — it
  /// invites rather than pretends, and no button offers what it cannot do.
  bool get isConnected;

  Future<String> write(Article article);
}

/// The state of things today: no model behind it.
class UnconnectedStories implements ArticleStoryRepository {
  const UnconnectedStories();

  @override
  bool get isConnected => false;

  @override
  Future<String> write(Article article) async => throw const StoryUnavailable();
}

class StoryUnavailable implements Exception {
  const StoryUnavailable();

  @override
  String toString() => 'No model is connected to this app yet.';
}

final articleStoryRepositoryProvider = Provider<ArticleStoryRepository>((ref) {
  return const UnconnectedStories();
});
