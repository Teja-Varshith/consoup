import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/quiz/repository/quiz_repository.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/brand.dart';

/// The way in from the home screen, with today's state and the streak on it.
class QuizBanner extends ConsumerWidget {
  const QuizBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final progress = ref.watch(quizProgressProvider);
    final today = ref.watch(quizClockProvider)();
    final streak = progress?.streak(today) ?? 0;
    final done = progress?.doneOn(today) ?? false;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: DepthCard(
        onTap: () => context.push(AppRoute.quiz),
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.bolt_rounded,
              color: done ? AppColors.seal : AppColors.saffron,
              size: 30,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Quiz', style: theme.textTheme.titleLarge),
                  Text(
                    [
                      done ? 'Done today' : '5 questions a day',
                      if (streak > 0) '$streak day streak',
                    ].join(' · '),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.chakra),
          ],
        ),
      ),
    );
  }
}
