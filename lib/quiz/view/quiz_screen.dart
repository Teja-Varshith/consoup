import 'package:indian_constitution/shared/brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/quiz/model/quiz.dart';
import 'package:indian_constitution/quiz/model/quiz_progress.dart';
import 'package:indian_constitution/quiz/repository/quiz_repository.dart';
import 'package:indian_constitution/quiz/view/mock_screen.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/section_tile.dart';

/// Everything to practise with: today's five, topics, mistakes and mock tests.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final bank = ref.watch(quizBankProvider);
    final progress = ref.watch(quizProgressProvider);
    final today = ref.watch(quizClockProvider)();

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(title: const Text('Quiz')),
      body: bank.hasError
          ? const Center(child: Text('The questions could not be read.'))
          : bank.value == null || progress == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              children: [
                _Today(progress: progress, today: today),
                const SizedBox(height: 16),
                DepthCard(
                  onTap: () => context.push(AppRoute.quizLessons),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shield,
                        color: AppColors.chakra,
                        size: 30,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Lessons', style: theme.textTheme.titleLarge),
                            Text(
                              'Read a page, then match it',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
                const ListHeading('Practise by topic'),
                for (final (i, topic) in bank.value!.topics.indexed)
                  _topic(context, i, topic, bank.value!, progress),
                const ListHeading('Your mistakes'),
                SectionTile(
                  badge: '${_mistakes(bank.value!, progress).length}',
                  title: 'Mistakes list',
                  subtitle: 'A question leaves the list once you get it right',
                  accent: AppColors.danger,
                  onTap: () => context.push(AppRoute.quizMistakes),
                ),
                const ListHeading('Mock test'),
                for (final MapEntry(key: size, value: time)
                    in mockPapers.entries)
                  SectionTile(
                    badge: '$size',
                    title: '$size questions in ${time.inMinutes} minutes',
                    subtitle: [
                      '+2 right, −⅔ wrong',
                      if (progress.mockBest[size] case final best?)
                        'best ${formatMarks(best)} of ${size * 2}',
                    ].join(' · '),
                    accent: AppColors.chakra,
                    onTap: () => context.push(AppRoute.quizMockPath(size)),
                  ),
                const SizedBox(height: 20),
                Text(
                  'Questions were written with AI from the text in this app '
                  'and have not been checked by a lawyer. Each shows its '
                  'source.',
                  style: theme.reading.meta,
                ),
              ],
            ),
    );
  }

  static Iterable<Question> _mistakes(QuizBank bank, QuizProgress progress) => [
    for (final id in progress.mistakes) ?bank.byId[id],
  ];

  Widget _topic(
    BuildContext context,
    int index,
    QuizTopic topic,
    QuizBank bank,
    QuizProgress progress,
  ) {
    final questions = bank.ofTopic(topic.id);
    final tried = questions.where((q) => progress.seen.contains(q.id)).length;
    return SectionTile(
      badge: '${index + 1}',
      title: topic.name,
      subtitle: '$tried of ${questions.length} tried',
      accent: AppColors.seal,
      progress: questions.isEmpty ? 0 : tried / questions.length,
      onTap: () => context.push(AppRoute.quizTopicPath(topic.id)),
    );
  }
}

class _Today extends StatelessWidget {
  final QuizProgress progress;
  final DateTime today;

  const _Today({required this.progress, required this.today});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final streak = progress.streak(today);
    final done = progress.doneOn(today);
    final started =
        progress.dailyDay == dayKey(today) && progress.dailyPicks.isNotEmpty;

    return DepthCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Daily quiz', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            done
                ? 'Done for today. Come back tomorrow.'
                : 'Five questions, new every day.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
          Text(
            progress.bestStreak == 0
                ? 'Start a streak today'
                : '$streak day streak · best ${progress.bestStreak}',
            style: theme.textTheme.titleMedium?.copyWith(
              color: AppColors.saffron,
            ),
          ),
          const SizedBox(height: 16),
          DepthButton(
            done
                ? 'See today’s result'
                : started
                ? 'Carry on'
                : 'Start today’s quiz',
            onPressed: () => context.push(AppRoute.quizDaily),
          ),
        ],
      ),
    );
  }
}
