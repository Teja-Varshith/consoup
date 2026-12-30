import 'package:indian_constitution/shared/brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/quiz/model/quiz.dart';
import 'package:indian_constitution/quiz/model/quiz_progress.dart';
import 'package:indian_constitution/quiz/repository/quiz_repository.dart';
import 'package:indian_constitution/quiz/view/question_view.dart';
import 'package:indian_constitution/quiz/view/share_card.dart';
import 'package:indian_constitution/shared/analytics.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

enum QuizMode { daily, topic, mistakes }

/// Questions one at a time, each marked as soon as it is answered.
class QuizSessionScreen extends ConsumerStatefulWidget {
  final QuizMode mode;

  /// For [QuizMode.topic].
  final String topic;

  const QuizSessionScreen({super.key, required this.mode, this.topic = ''});

  @override
  ConsumerState<QuizSessionScreen> createState() => _QuizSessionState();
}

class _QuizSessionState extends ConsumerState<QuizSessionScreen> {
  final _plate = GlobalKey();
  final _scroll = ScrollController();

  /// Chosen once, when both the bank and the progress have loaded: answering
  /// changes the progress, which must not change the questions.
  List<Question>? _questions;
  late DateTime _day;
  final _picks = <int>[];
  int _at = 0;
  bool _finished = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _start(QuizBank bank, QuizProgress progress) {
    _day = ref.read(quizClockProvider)();
    switch (widget.mode) {
      case QuizMode.daily:
        // Carried on from where it was left, so leaving is not a second go.
        final saved = [for (final id in progress.dailyIds) ?bank.byId[id]];
        final resume =
            progress.dailyDay == dayKey(_day) && saved.length == dailySize;
        _questions = resume ? saved : bank.daily(_day);
        if (resume) _picks.addAll(progress.dailyPicks.take(dailySize));
        _finished = _picks.length == dailySize;
        _at = _finished ? 0 : _picks.length;
      case QuizMode.topic:
        _questions = bank.practice(widget.topic, progress.seen);
      case QuizMode.mistakes:
        _questions = ([
          for (final id in progress.mistakes) ?bank.byId[id],
        ]..shuffle()).take(practiceSize).toList();
    }
  }

  void _pick(int option) {
    if (_picks.length > _at) return;
    final question = _questions![_at];
    setState(() => _picks.add(option));
    ref.read(quizProgressProvider.notifier).change((p) {
      var next = p.answered(question.id, right: option == question.answer);
      if (widget.mode == QuizMode.daily) {
        next = next.copyWith(
          dailyDay: dayKey(_day),
          dailyIds: [for (final q in _questions!) q.id],
          dailyPicks: [..._picks],
        );
        if (_picks.length == dailySize) next = next.completed(_day);
      }
      return next;
    });
  }

  void _next() {
    if (_at + 1 < _questions!.length) {
      setState(() => _at++);
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } else {
      ref
          .read(analyticsProvider)
          .quizFinished(widget.mode.name, _score, _questions!.length);
      setState(() => _finished = true);
    }
  }

  int get _score => [
    for (final (i, pick) in _picks.indexed)
      if (pick == _questions![i].answer) i,
  ].length;

  @override
  Widget build(BuildContext context) {
    final bank = ref.watch(quizBankProvider).value;
    final progress = ref.watch(quizProgressProvider);
    if (_questions == null && bank != null && progress != null) {
      _start(bank, progress);
    }
    final questions = _questions;

    final title = switch (widget.mode) {
      QuizMode.daily => 'Daily quiz',
      QuizMode.mistakes => 'Mistakes',
      QuizMode.topic =>
        bank?.topics.where((t) => t.id == widget.topic).firstOrNull?.name ??
            'Practice',
    };

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(title: Text(title)),
      body: questions == null
          ? const Center(child: CircularProgressIndicator())
          : questions.isEmpty
          ? Center(
              child: Text(
                'Nothing to practise here.',
                style: Theme.of(context).reading.articleBody,
              ),
            )
          : _finished
          ? _result(context, questions)
          : _question(context, questions),
    );
  }

  Widget _question(BuildContext context, List<Question> questions) {
    final answered = _picks.length > _at;
    return Column(
      children: [
        LinearProgressIndicator(
          value: _picks.length / questions.length,
          minHeight: 2,
          backgroundColor: AppColors.rule,
        ),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: [
              Text(
                'Question ${_at + 1} of ${questions.length}',
                style: Theme.of(context).reading.meta,
              ),
              const SizedBox(height: 8),
              QuestionView(
                question: questions[_at],
                picked: answered ? _picks[_at] : null,
                reveal: answered,
                onPick: answered ? null : _pick,
              ),
            ],
          ),
        ),
        if (answered)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: DepthButton(
                _at + 1 < questions.length ? 'Next' : 'See result',
                onPressed: _next,
              ),
            ),
          ),
      ],
    );
  }

  Widget _result(BuildContext context, List<Question> questions) {
    final theme = Theme.of(context);
    final daily = widget.mode == QuizMode.daily;
    final streak = ref.watch(quizProgressProvider)?.streak(_day) ?? 0;
    final marks = [
      for (final (i, q) in questions.indexed) _picks[i] == q.answer,
    ];

    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      children: [
        if (daily) ...[
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.ruleStrong),
              ),
              child: RepaintBoundary(
                key: _plate,
                child: ShareCard(day: _day, marks: marks, streak: streak),
              ),
            ),
          ),
          const SizedBox(height: 16),
          DepthButton(
            'Share result',
            onPressed: () => shareCard(
              _plate,
              'I scored $_score of ${questions.length} on today’s ConSoup quiz.',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'A new quiz comes tomorrow.',
            textAlign: TextAlign.center,
            style: theme.reading.meta,
          ),
        ] else
          Text(
            'You scored $_score of ${questions.length}.',
            style: theme.textTheme.headlineMedium,
          ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => context.pop(),
          child: const Text('Back to quizzes'),
        ),
        for (final (i, q) in questions.indexed) ...[
          const Divider(height: 48),
          QuestionView(question: q, picked: _picks[i], reveal: true),
        ],
      ],
    );
  }
}
