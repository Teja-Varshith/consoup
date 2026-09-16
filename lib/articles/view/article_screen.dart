import 'dart:io';
import 'dart:ui' as ui;

import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/articles/model/article.dart';
import 'package:indian_constitution/articles/model/constitution_part.dart';
import 'package:indian_constitution/articles/repository/article_story_repository.dart';
import 'package:indian_constitution/main.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/analytics.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// One article, in as many readings as we can give it.
///
/// Three, behind tabs: the article as enacted, the same article in plain words,
/// and a story in which it decides what happens to somebody.
///
/// The first two are content and arrive with the app — the article and, where
/// it has been written, [Article.simplified]. Only the story is made on the
/// spot, by a model, and that is not connected yet; see
/// [ArticleStoryRepository].
///
/// Tabs rather than one long page because the three are the *same* article and
/// you want one of them at a time, not all three in a row. And tabs rather than
/// a button for the story: a feature nobody finds is not a flagship, and one
/// sitting in the open behind its own name is hard to miss.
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
      final directory = await getTemporaryDirectory();
      final file = await File(
        '${directory.path}/article-${widget.article.number}.png',
      ).writeAsBytes(data.buffer.asUint8List(), flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          subject: '${widget.article.label} — ${widget.article.title}',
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

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.paper,
        appBar: AppBar(
          title: Text(article.label),
          actions: [
            IconButton(
              onPressed: () => ref
                  .read(articleProgressControllerProvider)
                  .toggleBookmark(article.number),
              // Filled once it is kept, outline while it is not. Iconsax names
              // the *filled* glyph plainly and suffixes the outline with
              // `_copy`, which is the opposite way round to how it reads.
              icon: Icon(bookmarked ? Iconsax.bookmark : Iconsax.bookmark_copy),
              color: bookmarked ? AppColors.chakra : null,
              tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark',
            ),
            IconButton(
              onPressed: _sharing ? null : _share,
              icon: _sharing
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  // Outline, to sit at the same weight as the bookmark beside
                  // it — sharing has no on state for a filled one to mean.
                  : const Icon(Iconsax.share_copy),
              tooltip: 'Share',
            ),
            const SizedBox(width: 4),
          ],
        ),
        bottomNavigationBar: _ReadBar(article: article),
        // The picture starts here, below the chrome: the app bar and the button
        // under it are this app's furniture, not the article.
        body: RepaintBoundary(
          key: _plate,
          child: ColoredBox(
            // The scaffold's own ground is painted outside the boundary, so
            // without this the shared picture comes out on transparency.
            color: AppColors.paper,
            child: NestedScrollView(
              headerSliverBuilder: (context, _) => [
                SliverToBoxAdapter(
                  child: _Heading(article: article, part: widget.part),
                ),
              ],
              // The strip stays put while the heading above it scrolls away —
              // it is in the body, which NestedScrollView does not scroll.
              body: Column(
                children: [
                  const _Strip(),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _TextPane(
                          text: article.text,
                          number: article.number,
                        ),
                        _PlainPane(article: article),
                        _StoryPane(article: article),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the article is called, and where it sits.
class _Heading extends StatelessWidget {
  final Article article;
  final ConstitutionPart? part;

  const _Heading({required this.article, required this.part});

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;
    final part = this.part;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (part != null) ...[
            Text(
              'PART ${part.numeral} · ${part.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: reading.meta.copyWith(color: AppColors.seal),
            ),
            const SizedBox(height: 10),
          ],
          // Uncapped: a marginal heading is the whole of what an article is
          // called, and some of them run to thirty words.
          Text(article.title, style: reading.articleTitle),
        ],
      ),
    );
  }
}

/// The three readings, named.
class _Strip extends StatelessWidget {
  const _Strip();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.rule)),
      ),
      child: TabBar(
        labelColor: AppColors.chakra,
        unselectedLabelColor: AppColors.inkMuted,
        indicatorColor: AppColors.chakra,
        // Under the words, not the whole third of the bar — a rule the width of
        // a label reads as underlining it.
        indicatorSize: TabBarIndicatorSize.label,
        indicatorWeight: 2,
        // The strip draws its own rule above, in the app's own colour.
        dividerColor: Colors.transparent,
        labelStyle: textTheme.titleSmall?.copyWith(fontSize: 12.5),
        unselectedLabelStyle: textTheme.titleSmall?.copyWith(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
        tabs: const [
          Tab(text: 'Article'),
          Tab(text: 'Plain words'),
          Tab(
            // The one thing on this screen nobody else does, so it carries a
            // mark as well as a name.
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Iconsax.magicpen, size: 15),
                SizedBox(width: 6),
                Text('Story'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The article as enacted.
class _TextPane extends ConsumerWidget {
  final String text;
  final String number;

  const _TextPane({required this.text, required this.number});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = Theme.of(context).reading;
    final amendments = ref.watch(amendmentsForArticleProvider(number));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: reading.articleBody),

          // What this article has been through. The article text alone reads as
          // though it has always said this; the list is what shows it was
          // argued over — and it is the way back out into the amendments.
          if (amendments.isNotEmpty) ...[
            const SizedBox(height: 30),
            const Divider(height: 1, color: AppColors.rule),
            const SizedBox(height: 18),
            Text('Amended by', style: reading.meta),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final amendment in amendments)
                  ActionChip(
                    label: Text('${amendment.ordinal} · ${amendment.year}'),
                    onPressed: () =>
                        context.push(AppRoute.amendmentPath(amendment.number)),
                  ),
              ],
            ),
          ],

        ],
      ),
    );
  }
}

/// The article in plain words, as written into the text itself.
///
/// Read straight off [Article.simplified] — no model, no waiting, no button.
/// The plain reading of an article is the same words for every reader, so it is
/// content: written once into `assets/constitution.json` and shipped, which
/// also means it is there with no signal and costs nothing to open.
class _PlainPane extends StatelessWidget {
  final Article article;

  const _PlainPane({required this.article});

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;
    final simplified = article.simplified;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
      child: simplified == null
          // Said plainly rather than dressed up as a feature in waiting: this
          // one has not been written yet, and no amount of interface changes
          // that.
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Mark(icon: Iconsax.lamp_on),
                const SizedBox(height: 18),
                Text(
                  'Not yet put in plain words',
                  style: reading.articleTitle.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 10),
                Text(
                  'This article has not been rewritten yet. The article itself '
                  'is on the first tab, exactly as it was enacted.',
                  style: reading.articleLead.copyWith(fontSize: 16),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(simplified, style: reading.articleBody),
                const SizedBox(height: 28),
                const Divider(height: 1, color: AppColors.rule),
                const SizedBox(height: 14),
                // Not a legal disclaimer bolted on at the end — a reader has to
                // be able to tell which of these two tabs is the law. This one
                // is a rewording written to be understood; the other is the
                // text that actually governs, and only one of them can be
                // quoted at anybody.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Iconsax.info_circle,
                      size: 15,
                      color: reading.meta.color,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'A plain-language rewording, not the enacted text. '
                        'It is written to be understood, not relied on — the '
                        'article itself is on the first tab.',
                        style: reading.meta,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

/// The story, and the asking for it.
class _StoryPane extends ConsumerStatefulWidget {
  final Article article;

  const _StoryPane({required this.article});

  @override
  ConsumerState<_StoryPane> createState() => _StoryPaneState();
}

class _StoryPaneState extends ConsumerState<_StoryPane>
        // Without this, moving to another tab throws away whatever was written and
        // coming back would ask the model for it again.
        with
        AutomaticKeepAliveClientMixin {
  AsyncValue<String>? _written;

  @override
  bool get wantKeepAlive => true;

  Future<void> _write() async {
    setState(() => _written = const AsyncValue.loading());

    try {
      final text = await ref
          .read(articleStoryRepositoryProvider)
          .write(widget.article);
      if (mounted) setState(() => _written = AsyncValue.data(text));
    } catch (error, stack) {
      if (mounted) setState(() => _written = AsyncValue.error(error, stack));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final written = _written;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
      child: switch (written) {
        AsyncData(:final value) => _Written(text: value, onAgain: _write),
        AsyncLoading() => const _Writing(),
        AsyncError(:final error) => _Invitation(
          onWrite: _write,
          problem: '$error',
        ),
        _ => _Invitation(onWrite: _write),
      },
    );
  }
}

/// The offer, before a story has been written.
class _Invitation extends ConsumerWidget {
  final VoidCallback onWrite;

  /// Set when the last attempt failed.
  final String? problem;

  const _Invitation({required this.onWrite, this.problem});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = Theme.of(context).reading;
    final connected = ref.watch(articleStoryRepositoryProvider).isConnected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Mark(icon: Iconsax.magicpen),
        const SizedBox(height: 18),
        Text(
          'This article, in somebody’s life',
          style: reading.articleTitle.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 10),
        Text(
          'A short story in which this article is what decides the ending. The '
          'law is easiest to hold on to once you have watched it do something '
          'to someone.',
          style: reading.articleLead.copyWith(fontSize: 16),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          // Held shut rather than hidden while there is no model behind it:
          // what the app is going to do is worth seeing before it can do it.
          onPressed: connected ? onWrite : null,
          icon: const Icon(Iconsax.magicpen, size: 18),
          label: const Text('Write the story'),
        ),
        if (!connected || problem != null) ...[
          const SizedBox(height: 12),
          Text(
            connected
                ? 'That did not work: $problem'
                : 'Not connected to a model yet — this is where it will run.',
            style: reading.meta.copyWith(height: 1.5),
          ),
        ],
      ],
    );
  }
}

/// The tinted square an empty pane leads with.
class _Mark extends StatelessWidget {
  final IconData icon;

  const _Mark({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      width: 46,
      decoration: BoxDecoration(
        color: AppColors.chakra.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.chakra.withValues(alpha: 0.18)),
      ),
      child: Icon(icon, size: 21, color: AppColors.chakra),
    );
  }
}

class _Writing extends StatelessWidget {
  const _Writing();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          const SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          ),
          const SizedBox(height: 16),
          Text('Writing…', style: Theme.of(context).reading.meta),
        ],
      ),
    );
  }
}

/// What the model wrote, said to be that.
class _Written extends StatelessWidget {
  final String text;
  final VoidCallback onAgain;

  const _Written({required this.text, required this.onAgain});

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: reading.articleBody),
        const SizedBox(height: 22),
        const Divider(color: AppColors.rule, height: 1),
        const SizedBox(height: 12),
        // Not a disclaimer in small print at the foot of the app: this is a
        // machine's reading of a constitutional provision, sitting one swipe
        // from the provision itself, and it has to say so where it is read.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Iconsax.magic_star,
                size: 13,
                color: AppColors.inkMuted,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Written by a model from the article. Read it as a way in, not '
                'as the law.',
                style: reading.meta.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onAgain,
            icon: const Icon(Iconsax.refresh, size: 16),
            label: const Text('Write another'),
          ),
        ),
      ],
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

    void toggle() =>
        ref.read(articleProgressControllerProvider).toggleRead(article.number);

    return Material(
      color: AppColors.surface,
      shape: const Border(top: BorderSide(color: AppColors.rule)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              _Step(icon: Icons.chevron_left_rounded, to: neighbours.previous),
              const SizedBox(width: 10),
              Expanded(
                child: read
                    ? OutlinedButton.icon(
                        onPressed: toggle,
                        // Filled, because this is the done state.
                        icon: const Icon(Iconsax.tick_circle, size: 18),
                        label: const Text('Read'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.seal,
                          side: const BorderSide(color: AppColors.seal),
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: toggle,
                        icon: const Icon(Iconsax.tick_circle_copy, size: 18),
                        label: const Text('Mark as read'),
                      ),
              ),
              const SizedBox(width: 10),
              _Step(icon: Icons.chevron_right_rounded, to: neighbours.next),
            ],
          ),
        ),
      ),
    );
  }
}

/// One step along the Part, or nothing to step to.
class _Step extends StatelessWidget {
  final IconData icon;

  /// Null at the ends of a Part, which leaves the arrow there but dead — a
  /// button that vanishes at the edges moves the two beside it every time.
  final Article? to;

  const _Step({required this.icon, required this.to});

  @override
  Widget build(BuildContext context) {
    final to = this.to;
    final enabled = to != null;

    return Tooltip(
      message: enabled ? to.label : '',
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: enabled ? AppColors.ruleStrong : AppColors.rule,
          ),
        ),
        child: InkWell(
          // Replaced, not pushed: reading a Part through should not leave forty
          // articles stacked under the back button, all of them the same screen.
          onTap: enabled
              ? () => context.pushReplacement(AppRoute.articlePath(to.number))
              : null,
          child: SizedBox(
            height: 52,
            width: 46,
            child: Icon(
              icon,
              size: 26,
              color: enabled
                  ? AppColors.chakra
                  : AppColors.inkMuted.withValues(alpha: 0.35),
            ),
          ),
        ),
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
