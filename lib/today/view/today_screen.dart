import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/bills/model/bill.dart' show shortDate;
import 'package:indian_constitution/home/view/app_bottom_nav.dart';
import 'package:indian_constitution/reading/reading_scale.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/official_source.dart';
import 'package:indian_constitution/shared/play_link.dart';
import 'package:indian_constitution/today/model/news_card.dart';
import 'package:indian_constitution/today/repository/news_repository.dart';
import 'package:share_plus/share_plus.dart';

/// Current affairs, one story to a screen. Swipe up for the next.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  final _pages = PageController();
  String? _category;
  int _at = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _pick(String? category) {
    setState(() {
      _category = category;
      _at = 0;
    });
    if (_pages.hasClients) _pages.jumpToPage(0);
  }

  void _go(int page) => _pages.animateToPage(
    page,
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    final news = ref.watch(newsProvider);
    final all = news.value ?? const <NewsCard>[];
    final present = {for (final card in all) card.category};
    // A category can empty out when its last card is taken down.
    final category = present.contains(_category) ? _category : null;
    final cards = [
      for (final card in all)
        if (category == null || card.category == category) card,
    ];
    final at = cards.isEmpty ? 0 : _at.clamp(0, cards.length - 1);

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        title: const Text('Current affairs'),
        actions: const [TextSizeButton(), SizedBox(width: 4)],
      ),
      bottomNavigationBar: const AppBottomNav(current: AppDestination.today),
      body: Column(
        children: [
          if (present.length > 1)
            SizedBox(
              height: 60,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  for (final (id, label) in [
                    (null, 'All'),
                    for (final MapEntry(:key, :value) in newsCategories.entries)
                      if (present.contains(key)) (key, value),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Center(
                        child: ChoiceChip(
                          label: Text(label),
                          selected: category == id,
                          showCheckmark: false,
                          onSelected: (_) => _pick(id),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: cards.isNotEmpty
                ? PageView.builder(
                    controller: _pages,
                    scrollDirection: Axis.vertical,
                    itemCount: cards.length,
                    onPageChanged: (page) => setState(() => _at = page),
                    itemBuilder: (_, i) => StoryView(
                      cards[i],
                      onLesson: cards[i].pairs.isEmpty
                          ? null
                          : () =>
                                context.push(AppRoute.lessonPath(cards[i].id)),
                    ),
                  )
                : Center(
                    child: news.isLoading
                        ? const CircularProgressIndicator()
                        : Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              news.hasError
                                  ? 'The news could not be loaded. Check your '
                                        'connection and open this page again.'
                                  : 'No stories yet. New ones appear here as '
                                        'they are published.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).reading.articleBody,
                            ),
                          ),
                  ),
          ),
          if (cards.isNotEmpty)
            _Foot(
              card: cards[at],
              at: at,
              of: cards.length,
              onPrevious: at > 0 ? () => _go(at - 1) : null,
              onNext: at < cards.length - 1 ? () => _go(at + 1) : null,
            ),
        ],
      ),
    );
  }
}

/// One story in full, as the pile and a lesson both show it.
class StoryView extends StatelessWidget {
  final NewsCard card;

  /// Null hides the way into a lesson.
  final VoidCallback? onLesson;

  const StoryView(this.card, {super.key, this.onLesson});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = theme.reading.articleBody;
    return Scaled(
      // Only scrolls when large text makes a story taller than the screen;
      // otherwise a swipe goes straight to the next one.
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        primary: false,
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.rich(
              TextSpan(
                text: card.categoryLabel,
                style: const TextStyle(
                  color: AppColors.saffron,
                  fontWeight: FontWeight.w700,
                ),
                children: [
                  TextSpan(
                    text: ', ${shortDate(card.day)}',
                    style: const TextStyle(
                      color: AppColors.inkMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
              style: theme.reading.meta,
            ),
            const SizedBox(height: 10),
            Text(card.headline, style: theme.textTheme.headlineLarge),
            const SizedBox(height: 16),
            Text(card.what, style: body),
            if (card.why.isNotEmpty) ...[
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.only(left: 16),
                decoration: const BoxDecoration(
                  border: Border(
                    left: BorderSide(color: AppColors.chakra, width: 3),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Why it matters',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.chakra,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(card.why, style: body.copyWith(height: 1.5)),
                  ],
                ),
              ),
            ],
            if (onLesson != null) ...[
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: onLesson,
                icon: const Icon(Icons.shield_outlined, size: 20),
                label: const Text('Start a lesson'),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 18,
              children: [
                for (final number in card.articles)
                  _Link(
                    'Read Article $number',
                    AppColors.seal,
                    () => context.push(AppRoute.articlePath(number)),
                  ),
              ],
            ),
            if (card.sources.isNotEmpty)
              Wrap(
                spacing: 14,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('From', style: theme.reading.meta),
                  for (final source in card.sources)
                    if (source.url case final url?)
                      _Link(
                        source.name,
                        AppColors.inkSoft,
                        () => OfficialSource.open(context, url),
                      )
                    else
                      Text(source.name, style: theme.reading.meta),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _Link(this.label, this.color, this.onTap);

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: color,
      padding: EdgeInsets.zero,
      minimumSize: const Size(48, 48),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        color: color,
        decoration: TextDecoration.underline,
        decorationColor: color.withValues(alpha: 0.4),
      ),
    ),
  );
}

/// Where you are in the pile, and a way through it without swiping.
class _Foot extends StatelessWidget {
  final NewsCard card;
  final int at;
  final int of;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  const _Foot({
    required this.card,
    required this.at,
    required this.of,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.rule)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 2, 12, 2),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${at + 1} of $of',
                style: Theme.of(context).reading.meta,
              ),
            ),
            IconButton(
              icon: const Icon(Iconsax.share_copy, size: 20),
              tooltip: 'Share',
              onPressed: () => SharePlus.instance.share(
                ShareParams(
                  text: [
                    card.headline,
                    card.what,
                    if (card.sources.isNotEmpty)
                      'Source: ${card.sources.map((s) => s.name).join(', ')}',
                    'Daily law and current affairs on ConSoup: $playLink',
                  ].join('\n\n'),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.keyboard_arrow_up_rounded),
              tooltip: 'Previous story',
              onPressed: onPrevious,
            ),
            IconButton(
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              tooltip: 'Next story',
              onPressed: onNext,
            ),
          ],
        ),
      ),
    );
  }
}
