import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/quiz/model/quiz.dart';
import 'package:indian_constitution/quiz/repository/quiz_repository.dart';
import 'package:indian_constitution/reading/reading_scale.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// Read a page, then match what was on it, a few times over.
class LessonScreen extends ConsumerStatefulWidget {
  final String topic;

  const LessonScreen({super.key, required this.topic});

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  /// Even steps read, odd steps check.
  int _step = 0;
  int _right = 0;
  int _of = 0;

  void _close() =>
      context.canPop() ? context.pop() : context.go(AppRoute.quizLessons);

  @override
  Widget build(BuildContext context) {
    final bank = ref.watch(quizBankProvider);
    final pages = bank.value?.lesson(widget.topic) ?? const <LessonPage>[];
    final at = _step ~/ 2;

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Leave the lesson',
          onPressed: _close,
        ),
        titleSpacing: 0,
        title: pages.isEmpty
            ? null
            : _Steps(count: pages.length * 2, at: _step),
        actions: const [TextSizeButton(), SizedBox(width: 4)],
      ),
      body: SafeArea(
        child: pages.isEmpty
            ? Center(
                child: bank.isLoading
                    ? const CircularProgressIndicator()
                    : Text(
                        'There is no lesson here.',
                        style: Theme.of(context).reading.articleBody,
                      ),
              )
            : at >= pages.length
            ? _Done(right: _right, of: _of, onClose: _close)
            : _step.isEven
            ? _Read(
                key: ValueKey(_step),
                page: pages[at],
                number: '${at + 1} of ${pages.length}',
                onNext: () => setState(() => _step++),
              )
            : _Match(
                key: ValueKey(_step),
                page: pages[at],
                onReadAgain: () => setState(() => _step--),
                onDone: (right) => setState(() {
                  _right += right;
                  _of += pages[at].pairs.length;
                  _step++;
                }),
              ),
      ),
    );
  }
}

/// A dot for each page and a shield for each check, with where you are.
class _Steps extends StatelessWidget {
  final int count;
  final int at;

  const _Steps({required this.count, required this.at});

  @override
  Widget build(BuildContext context) {
    final step = min(at + 1, count);
    return Semantics(
      label: 'Step $step of $count',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.chakra,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < count; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    i.isEven ? Icons.circle : Icons.shield,
                    size: i.isEven ? 20 : 17,
                    color: i == at
                        ? AppColors.saffronBright
                        : AppColors.surface.withValues(
                            alpha: i < at ? 0.95 : 0.3,
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The rounded sheet each step sits on.
class _Sheet extends StatelessWidget {
  final Color color;
  final Widget child;

  const _Sheet({required this.color, required this.child});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(10, 6, 10, 10),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: AppColors.rule),
    ),
    child: child,
  );
}

class _Read extends StatelessWidget {
  final LessonPage page;
  final String number;
  final VoidCallback onNext;

  const _Read({
    super.key,
    required this.page,
    required this.number,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Sheet(
      color: AppColors.surface,
      child: Column(
        children: [
          Expanded(
            child: Scaled(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Page $number',
                      textAlign: TextAlign.center,
                      style: theme.reading.meta,
                    ),
                    const SizedBox(height: 18),
                    Text(page.title, style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 16),
                    Text(page.text, style: theme.reading.articleBody),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 18,
                      children: [
                        for (final source in page.sources)
                          if (source.path case final path?)
                            TextButton(
                              onPressed: () => context.push(path),
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: const Size(48, 48),
                              ),
                              child: Text('Read ${source.label}'),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: FilledButton(onPressed: onNext, child: const Text('Next')),
          ),
        ],
      ),
    );
  }
}

class _Match extends StatefulWidget {
  final LessonPage page;
  final VoidCallback onReadAgain;
  final ValueChanged<int> onDone;

  const _Match({
    super.key,
    required this.page,
    required this.onReadAgain,
    required this.onDone,
  });

  @override
  State<_Match> createState() => _MatchState();
}

class _MatchState extends State<_Match> {
  late final _pairs = widget.page.pairs;

  /// The order the meanings are shown in, never the order of the terms.
  late final List<int> _order = () {
    final order = List.generate(_pairs.length, (i) => i)
      ..shuffle(Random(widget.page.title.length));
    var same = true;
    for (var i = 0; i < order.length; i++) {
      same = same && order[i] == i;
    }
    return same ? [...order.skip(1), order.first] : order;
  }();

  /// Term to the meaning the reader put with it.
  final _links = <int, int>{};
  int? _term;
  int? _meaning;
  bool _shown = false;

  int get _right => _links.entries.where((e) => e.key == e.value).length;

  void _tap({int? term, int? meaning}) => setState(() {
    // Tapping something already matched takes that match apart.
    if (term != null && _links.remove(term) != null) return;
    if (meaning != null && _links.containsValue(meaning)) {
      _links.removeWhere((_, m) => m == meaning);
      return;
    }
    if (term != null) _term = _term == term ? null : term;
    if (meaning != null) _meaning = _meaning == meaning ? null : meaning;
    if ((_term, _meaning) case (final int t, final int m)) {
      _links[t] = m;
      _term = _meaning = null;
    }
  });

  /// Which match a term is, counted as they were made.
  int? _number(int term) {
    final at = _links.keys.toList().indexOf(term);
    return at < 0 ? null : at + 1;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final light = theme.textTheme.titleMedium?.copyWith(
      color: AppColors.surface,
    );
    final all = _links.length == _pairs.length;

    return _Sheet(
      color: AppColors.chakra,
      child: Scaled(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 26, 16, 14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _shown
                              ? 'You matched $_right of ${_pairs.length}.'
                              : 'Match each one to what the page says '
                                    'about it.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppColors.surface,
                          ),
                        ),
                        const SizedBox(height: 24),
                        for (var row = 0; row < _pairs.length; row++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _row(row),
                          ),
                      ],
                    ),
                    Column(
                      children: [
                        const SizedBox(height: 16),
                        if (_shown)
                          _button('Next', () => widget.onDone(_right))
                        else
                          Row(
                            children: [
                              Expanded(
                                child: _button(
                                  'I don’t know',
                                  () => setState(() {
                                    _links.clear();
                                    _shown = true;
                                  }),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _button(
                                  'Confirm',
                                  all
                                      ? () => setState(() => _shown = true)
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 12),
                        Divider(
                          color: AppColors.surface.withValues(alpha: 0.3),
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.shield,
                              color: AppColors.surface,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(widget.page.title, style: light),
                            ),
                            TextButton(
                              onPressed: _shown ? null : widget.onReadAgain,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.surface,
                              ),
                              child: _shown
                                  ? const SizedBox.shrink()
                                  : const Text('Read again'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _button(String label, VoidCallback? onTap) => FilledButton(
    onPressed: onTap,
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.chakra,
      disabledBackgroundColor: AppColors.surface.withValues(alpha: 0.25),
      disabledForegroundColor: AppColors.surface.withValues(alpha: 0.6),
    ),
    child: Text(label, textAlign: TextAlign.center),
  );

  /// Before the answer, two shuffled columns; after it, each pair side by side.
  Widget _row(int row) {
    final meaning = _shown ? row : _order[row];
    final owner = _links.entries
        .where((e) => e.value == meaning)
        .map((e) => e.key)
        .firstOrNull;
    final right = _links[row] == row;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _Tile(
              _pairs[row].term,
              bold: true,
              picked: !_shown && _term == row,
              number: _shown ? null : _number(row),
              mark: _shown ? right : null,
              onTap: _shown ? null : () => _tap(term: row),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _Tile(
              _pairs[meaning].meaning,
              picked: !_shown && _meaning == meaning,
              number: _shown || owner == null ? null : _number(owner),
              onTap: _shown ? null : () => _tap(meaning: meaning),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String text;
  final bool bold;
  final bool picked;
  final int? number;

  /// Right or wrong, once the answer is shown.
  final bool? mark;
  final VoidCallback? onTap;

  const _Tile(
    this.text, {
    this.bold = false,
    this.picked = false,
    this.number,
    this.mark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = picked ? AppColors.ink : AppColors.surface;
    final matched = number != null;
    return Semantics(
      selected: picked,
      child: Material(
        color: picked ? AppColors.surface : AppColors.chakraDeep,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: matched ? AppColors.saffronBright : Colors.transparent,
            width: 2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (mark case final right?)
                  Icon(
                    right ? Icons.check_circle : Icons.cancel_outlined,
                    color: AppColors.surface,
                    size: 20,
                    semanticLabel: right ? 'Right' : 'Missed',
                  ),
                Text(
                  text,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: color,
                    fontWeight: bold ? FontWeight.w700 : null,
                  ),
                ),
                if (matched)
                  Text(
                    'Match $number',
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: color),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Done extends StatelessWidget {
  final int right;
  final int of;
  final VoidCallback onClose;

  const _Done({required this.right, required this.of, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.shield, size: 56, color: AppColors.chakra),
          const SizedBox(height: 16),
          Text(
            'Lesson done',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'You matched $right of $of.',
            textAlign: TextAlign.center,
            style: theme.reading.articleBody,
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: onClose,
            child: const Text('Back to the lessons'),
          ),
        ],
      ),
    );
  }
}
