import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/quiz/model/quiz.dart';
import 'package:indian_constitution/quiz/repository/quiz_repository.dart';
import 'package:indian_constitution/quiz/view/question_view.dart';
import 'package:indian_constitution/shared/analytics.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// UPSC Prelims marking: two marks a question, a third of that off for a wrong
/// answer, nothing for one left blank.
double mockMarks({required int right, required int wrong}) =>
    right * 2 - wrong * 2 / 3;

String formatMarks(double marks) =>
    marks.toStringAsFixed(2).replaceFirst(RegExp(r'\.00$'), '');

/// A timed paper. Nothing is marked until it is handed in.
class MockScreen extends ConsumerStatefulWidget {
  /// A key of [mockPapers].
  final int size;

  const MockScreen({super.key, required this.size});

  @override
  ConsumerState<MockScreen> createState() => _MockState();
}

class _MockState extends ConsumerState<MockScreen> {
  List<Question>? _questions;
  final _picks = <int, int>{};

  /// A time of day rather than a count of ticks, so that time spent with the
  /// app in the background still counts.
  late DateTime _deadline;
  Timer? _timer;
  int _at = 0;
  bool _finished = false;

  int get _size =>
      mockPapers.containsKey(widget.size) ? widget.size : mockPapers.keys.first;

  Duration get _left {
    final left = _deadline.difference(ref.read(quizClockProvider)());
    return left.isNegative ? Duration.zero : left;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start(QuizBank bank) {
    _questions = bank.mock(_size);
    _deadline = ref.read(quizClockProvider)().add(mockPapers[_size]!);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_left == Duration.zero) {
        _submit();
      } else {
        setState(() {});
      }
    });
  }

  int get _right => [
    for (final MapEntry(:key, :value) in _picks.entries)
      if (value == _questions![key].answer) key,
  ].length;

  double get _marks => mockMarks(right: _right, wrong: _picks.length - _right);

  void _submit() {
    if (_finished) return;
    _timer?.cancel();
    // Closes the question list or the hand-in prompt if time ran out under it.
    Navigator.of(context).popUntil((route) => route is PageRoute);
    setState(() => _finished = true);
    ref.read(quizProgressProvider.notifier).change((p) {
      var next = p;
      for (final MapEntry(:key, :value) in _picks.entries) {
        final q = _questions![key];
        next = next.answered(q.id, right: value == q.answer);
      }
      final best = next.mockBest[_size];
      return best != null && best >= _marks
          ? next
          : next.copyWith(mockBest: {...next.mockBest, _size: _marks});
    });
    ref.read(analyticsProvider).quizFinished('mock$_size', _right, _size);
  }

  Future<bool> _confirm(String title, String body, String yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(false),
              child: const Text('Keep going'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(true),
              child: Text(yes),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _handIn() async {
    final blank = _questions!.length - _picks.length;
    final sure = await _confirm(
      'Hand in the test?',
      blank == 0 ? 'You have answered every question.' : '$blank not answered.',
      'Hand in',
    );
    if (sure && mounted) _submit();
  }

  Future<void> _leave() async {
    final sure = await _confirm(
      'Leave the test?',
      'This paper will not be saved or marked.',
      'Leave',
    );
    if (sure && mounted && !_finished) context.pop();
  }

  void _showList() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheet).height * 0.7,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _questions!.length; i++)
                ChoiceChip(
                  label: Text('${i + 1}'),
                  tooltip: _picks.containsKey(i) ? 'Answered' : 'Not answered',
                  selected: _picks.containsKey(i),
                  showCheckmark: false,
                  selectedColor: AppColors.chakra.withValues(alpha: 0.18),
                  onSelected: (_) {
                    Navigator.of(sheet).pop();
                    setState(() => _at = i);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bank = ref.watch(quizBankProvider).value;
    final loaded = ref.watch(quizProgressProvider) != null;
    if (_questions == null && bank != null && loaded) _start(bank);
    final questions = _questions;

    if (questions == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Mock test')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_finished) return _result(context, questions);

    final left = _left;
    final clock =
        '${left.inMinutes}:${'${left.inSeconds % 60}'.padLeft(2, '0')}';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: AppColors.paper,
        appBar: AppBar(
          title: Text(
            clock,
            style: left.inMinutes < 2
                ? Theme.of(context).appBarTheme.titleTextStyle?.copyWith(
                    color: AppColors.danger,
                  )
                : null,
          ),
          actions: [
            TextButton(onPressed: _handIn, child: const Text('Hand in')),
            const SizedBox(width: 8),
          ],
        ),
        body: ListView(
          key: ValueKey(_at),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            Text(
              'Question ${_at + 1} of ${questions.length}',
              style: Theme.of(context).reading.meta,
            ),
            const SizedBox(height: 8),
            QuestionView(
              question: questions[_at],
              picked: _picks[_at],
              reveal: false,
              // Tapping the chosen option again clears it: a guess costs marks.
              onPick: (i) => setState(
                () => _picks[_at] == i ? _picks.remove(_at) : _picks[_at] = i,
              ),
            ),
          ],
        ),
        bottomNavigationBar: Material(
          color: AppColors.surface,
          shape: const Border(top: BorderSide(color: AppColors.rule)),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 52,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left_rounded),
                    tooltip: 'Previous question',
                    onPressed: _at > 0 ? () => setState(() => _at--) : null,
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: _showList,
                      child: Text(
                        '${_picks.length} of ${questions.length} answered',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right_rounded),
                    tooltip: 'Next question',
                    onPressed: _at < questions.length - 1
                        ? () => setState(() => _at++)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _result(BuildContext context, List<Question> questions) {
    final theme = Theme.of(context);
    final wrong = _picks.length - _right;
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(title: const Text('Mock test result')),
      // Built as it scrolls: a long paper is a hundred questions.
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        itemCount: questions.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${formatMarks(_marks)} of ${questions.length * 2} marks',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  '$_right right · $wrong wrong · '
                  '${questions.length - _picks.length} left blank',
                  style: theme.reading.meta,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => context.pop(),
                  child: const Text('Back to quizzes'),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Divider(height: 48),
              Text('Question $i', style: theme.reading.meta),
              const SizedBox(height: 8),
              QuestionView(
                question: questions[i - 1],
                picked: _picks[i - 1],
                reveal: true,
              ),
            ],
          );
        },
      ),
    );
  }
}
