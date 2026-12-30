import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/quiz/repository/quiz_repository.dart';
import 'package:indian_constitution/quiz/view/question_view.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// Every question answered wrong and not yet put right, with its answer.
class MistakesScreen extends ConsumerWidget {
  const MistakesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final bank = ref.watch(quizBankProvider).value;
    final progress = ref.watch(quizProgressProvider);
    final wrong = bank == null || progress == null
        ? null
        : [for (final id in progress.mistakes) ?bank.byId[id]];

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(title: const Text('Mistakes list')),
      body: wrong == null
          ? const Center(child: CircularProgressIndicator())
          : wrong.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'No mistakes to go over. Questions you get wrong are kept '
                  'here.',
                  textAlign: TextAlign.center,
                  style: theme.reading.articleBody,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              itemCount: wrong.length,
              itemBuilder: (_, i) => Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.rule)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(wrong[i].question, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      wrong[i].options[wrong[i].answer],
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: AppColors.seal,
                      ),
                    ),
                    SourceNote(wrong[i]),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: wrong == null || wrong.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: FilledButton(
                  onPressed: () => context.push(AppRoute.quizMistakesPractice),
                  child: const Text('Practise these'),
                ),
              ),
            ),
    );
  }
}
