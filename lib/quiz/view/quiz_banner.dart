import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/quiz/repository/quiz_repository.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';

/// The way in from the home screen: one line, with the streak on it.
class QuizBanner extends ConsumerWidget {
  const QuizBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final progress = ref.watch(quizProgressProvider);
    final today = ref.watch(quizClockProvider)();
    final streak = progress?.streak(today) ?? 0;
    final note = [
      progress?.doneOn(today) ?? false ? 'Done today' : '5 questions a day',
      if (streak > 0) '$streak day streak',
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: const Icon(Icons.quiz_outlined, color: AppColors.saffron),
          title: Text('Quiz', style: theme.textTheme.titleMedium),
          subtitle: Text(note, style: theme.textTheme.bodySmall),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.push(AppRoute.quiz),
        ),
      ),
    );
  }
}
