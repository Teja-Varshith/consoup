import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/quiz/repository/quiz_repository.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/section_tile.dart';

/// One read-and-match lesson for each topic.
class LessonsScreen extends ConsumerWidget {
  const LessonsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bank = ref.watch(quizBankProvider);
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(title: const Text('Lessons')),
      body: bank.value == null
          ? Center(
              child: bank.hasError
                  ? const Text('The lessons could not be read.')
                  : const CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              children: [
                for (final (i, topic) in bank.value!.topics.indexed)
                  SectionTile(
                    badge: '${i + 1}',
                    title: topic.name,
                    subtitle: bank.value!
                        .lesson(topic.id)
                        .map((page) => page.title)
                        .join(' · '),
                    accent: AppColors.chakra,
                    onTap: () => context.push(AppRoute.lessonPath(topic.id)),
                  ),
              ],
            ),
    );
  }
}
