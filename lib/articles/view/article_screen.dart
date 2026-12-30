import 'dart:io';
import 'dart:ui' as ui;

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/ai/explanation.dart';
import 'package:indian_constitution/ai/explanation_view.dart';
import 'package:indian_constitution/articles/model/article.dart';
import 'package:indian_constitution/articles/model/constitution_part.dart';
import 'package:indian_constitution/main.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/reading/clause_view.dart';
import 'package:indian_constitution/reading/reading_scale.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/analytics.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/play_link.dart';
import 'package:indian_constitution/shared/section_tile.dart';
import 'package:indian_constitution/shared/step_bar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// One article: the text as enacted, and the same thing explained.
class ArticleScreen extends ConsumerWidget {
  final String number;

  const ArticleScreen({super.key, required this.number});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(articleViewProvider(number));

    return view.when(
      loading: () => const _Plain(child: CircularProgressIndicator()),
      error: (error, _) =>
          const _Plain(child: Text('The text could not be read.')),
      data: (found) => found == null
          ? const _Plain(child: Text('There is no article by that number.'))
          : _ArticleView(article: found.article, part: found.part),
    );
  }
}

class _ArticleView extends ConsumerStatefulWidget {
  final Article article;
  final ConstitutionPart? part;

  const _ArticleView({required this.article, required this.part});

  @override
  ConsumerState<_ArticleView> createState() => _ArticleViewState();
}

class _ArticleViewState extends ConsumerState<_ArticleView> {
  /// Marks off the part of the screen that gets photographed when the article
  /// is shared.
  final _plate = GlobalKey();

  bool _sharing = false;

  /// 0 for the text, 1 for the explanation.
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Paired with `article_read` this gives the open-to-finish rate, which is
    // the honest measure of whether anyone is reading rather than glancing.
    // In initState rather than build so a rebuild does not count a second open.
    ref.read(analyticsProvider).articleOpened(widget.article.number);
  }

  /// Shares the article as a picture of itself.
  ///
  /// A screenshot rather than the text: what arrives in the other person's chat
  /// is the article set the way this app sets it, which travels further than a
  /// wall of pasted characters and needs no app to read it.
  ///
  /// Only what is on screen goes in the picture — that is what makes it a
  /// screenshot rather than an export — so it takes the tab you are on, as far
  /// down as you have scrolled it.
  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);

    try {
      final boundary =
          _plate.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      // Let the screen settle before photographing it.
      //
      // The setState above swapped a spinner into the share button, which
      // rebuilds this subtree and leaves the boundary marked as needing paint.
      // `toImage` refuses a boundary in that state — it asserts on it in debug
      // and hands back a stale frame in release — so the picture has to be
      // taken after the frame that setState asked for has actually run.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;

      // Three times the logical size, so type in the picture is as sharp as
      // type on the screen rather than a soft enlargement of it.
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null) return;

      // The cache, not documents: this is a file on its way out of the app, not
      // one the reader keeps, and the system may clear it whenever it likes.
      final bytes = data.buffer.asUint8List();
      final name = 'article-${widget.article.number}.png';
      final XFile file;
      if (kIsWeb) {
        file = XFile.fromData(bytes, mimeType: 'image/png', name: name);
      } else {
        final directory = await getTemporaryDirectory();
        final saved = await File(
          '${directory.path}/$name',
        ).writeAsBytes(bytes, flush: true);
        file = XFile(saved.path, mimeType: 'image/png');
      }

      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          subject: '${widget.article.label}: ${widget.article.title}',
          text: '${widget.article.label}: ${widget.article.title}\n$playLink',
        ),
      );
    } on MissingPluginException {
      // Sharing and the cache directory are both plugins, and plugins are bound
      // at launch — a hot reload cannot add them to a running build.
      showSnackbar(
        'Restart the app',
        'Sharing was added since this build started. Stop it and run again.',
        ContentType.warning,
      );
    } catch (error, stack) {
      // Said out loud rather than swallowed: every failure here is a different
      // problem, and "it did not work" names none of them.
      debugPrint('Share failed: $error\n$stack');
      showSnackbar('Could not share', '$error', ContentType.failure);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final article = widget.article;
    final bookmarked = ref.watch(
      articleProgressProvider.select((it) => it.isBookmarked(article.number)),
    );
    // Only offered when there is something behind it.
    final explained =
        article.simplified != null ||
        (!article.repealed &&
            article.text.isNotEmpty &&
            ref.watch(explanationRepositoryProvider).isConnected);

    return DefaultTabController(
      length: explained ? 2 : 1,
      child: Scaffold(
        backgroundColor: AppColors.paper,
        appBar: AppBar(
          shape: const Border(),
          actions: [
            const TextSizeButton(),
            IconButton(
              onPressed: () => ref
                  .read(articleProgressControllerProvider)
                  .toggleBookmark(article.number),
              icon: Icon(bookmarked ? Iconsax.bookmark : Iconsax.bookmark_copy),
              color: bookmarked ? AppColors.chakra : null,
              tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark',
            ),
            IconButton(
              onPressed: _sharing ? null : _share,
              icon: const Icon(Iconsax.share_copy),
              tooltip: 'Share',
            ),
            const SizedBox(width: 4),
          ],
        ),
        bottomNavigationBar: _ReadBar(article: article),
        // What gets photographed when the article is shared.
        body: RepaintBoundary(
          key: _plate,
          child: ColoredBox(
            color: AppColors.paper,
            // One scroll, not a scroll inside a scroll: a long title in large
            // type can be taller than a small phone.
            child: SizedBox.expand(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Heading(article: article, part: widget.part),
                    // Above the tabs, so it is read with the text and with the
                    // explanation, and is in a shared picture of either.
                    if (article.note case final note?) _Note(note),
                    if (explained)
                      _Strip(onTap: (i) => setState(() => _tab = i)),
                    if (explained && _tab == 1)
                      _ExplainedPane(article: article)
                    else
                      _TextPane(article: article),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final Article article;
  final ConstitutionPart? part;

  const _Heading({required this.article, required this.part});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preamble = article.number == '0';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!preamble)
            Text(
              article.number,
              style: theme.textTheme.displayLarge?.copyWith(
                fontSize: 60,
                height: 1.05,
                letterSpacing: -2,
                color: AppColors.chakra,
              ),
            ),
          const SizedBox(height: 6),
          Text(
            article.title,
            style: theme.textTheme.headlineMedium?.copyWith(height: 1.25),
          ),
          if (part case final part? when !preamble) ...[
            const SizedBox(height: 10),
            Text(
              'Part ${part.numeral}, ${part.name}',
              style: theme.reading.meta,
            ),
          ],
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  final String text;

  const _Note(this.text);

  @override
  Widget build(BuildContext context) {
    return Scaled(
      child: Container(
        margin: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        padding: const EdgeInsets.only(left: 16),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: AppColors.danger, width: 3)),
        ),
        child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
      ),
    );
  }
}

class _Strip extends StatelessWidget {
  final ValueChanged<int> onTap;

  const _Strip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleSmall;
    return TabBar(
      onTap: onTap,
      isScrollable: true,
      tabAlignment: TabAlignment.start,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      labelPadding: const EdgeInsets.only(right: 28),
      labelColor: AppColors.ink,
      unselectedLabelColor: AppColors.inkMuted,
      indicatorColor: AppColors.saffron,
      indicatorSize: TabBarIndicatorSize.label,
      indicatorWeight: 3,
      dividerColor: AppColors.rule,
      labelStyle: style?.copyWith(fontSize: 15),
      unselectedLabelStyle: style?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      tabs: const [
        Tab(text: 'Text'),
        Tab(text: 'Explained'),
      ],
    );
  }
}

/// The article as enacted, and what has changed it.
class _TextPane extends ConsumerWidget {
  final Article article;

  const _TextPane({required this.article});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = Theme.of(context).reading;
    final amendments = ref.watch(amendmentsForArticleProvider(article.number));

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (article.repealed || article.text.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'This article is no longer in force.',
                style: reading.articleBody.copyWith(
                  color: AppColors.danger,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          Scaled(child: ClauseView(article.text)),
          if (amendments.isNotEmpty) ...[
            const ListHeading('How it has changed'),
            for (final amendment in amendments.reversed)
              SectionTile(
                badge: '${amendment.year}',
                title: amendment.title,
                subtitle: '${amendment.ordinal} Amendment',
                accent: AppColors.saffron,
                onTap: () =>
                    context.push(AppRoute.amendmentPath(amendment.number)),
              ),
          ],
        ],
      ),
    );
  }
}

class _ExplainedPane extends StatelessWidget {
  final Article article;

  const _ExplainedPane({required this.article});

  @override
  Widget build(BuildContext context) {
    final written = article.simplified;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 40),
      child: Scaled(
        child: written != null
            ? ExplanationPart(text: written)
            : ExplanationView(
                query: ExplanationKey.article(article.number),
                builder: (_, it) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExplanationPart(text: it.summary),
                    ExplanationPart(
                      heading: 'Clause by clause',
                      points: it.list('points'),
                    ),
                    ExplanationPart(
                      heading: 'For example',
                      text: it.text('example'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Finishing an article, and stepping to the one either side of it.
///
/// The three together because they are the same moment: you reach the foot of
/// an article, you mark it, you go on to the next one. Sending the reader back
/// to the Part list between every article would make reading a Part through a
/// chore of forty round trips.
class _ReadBar extends ConsumerWidget {
  final Article article;

  const _ReadBar({required this.article});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final read = ref.watch(
      articleProgressProvider.select((it) => it.isRead(article.number)),
    );
    final neighbours = ref.watch(articleNeighboursProvider(article.number));

    StepTarget? target(Article? to) => to == null
        ? null
        : StepTarget(path: AppRoute.articlePath(to.number), label: to.label);

    return StepBar(
      previous: target(neighbours.previous),
      next: target(neighbours.next),
      center: ReadToggle(
        read: read,
        onPressed: () => ref
            .read(articleProgressControllerProvider)
            .toggleRead(article.number),
      ),
    );
  }
}

/// An empty screen with one thing on it, for when there is no article to show.
class _Plain extends StatelessWidget {
  final Widget child;

  const _Plain({required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(padding: const EdgeInsets.all(32), child: child),
      ),
    );
  }
}
