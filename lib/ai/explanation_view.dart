import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/ai/explanation.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// A summary, asked for as soon as it is on screen.
class ExplanationView extends ConsumerWidget {
  final ExplanationKey query;
  final Widget Function(BuildContext context, Explanation value) builder;

  const ExplanationView({
    super.key,
    required this.query,
    required this.builder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = Theme.of(context).reading;
    return ref
        .watch(explanationProvider(query))
        .when(
          skipLoadingOnRefresh: false,
          loading: () => const _Writing(),
          error: (error, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                error is ExplanationUnavailable
                    ? error.message
                    : 'No connection. Summaries need the internet the first '
                          'time; after that they stay on your phone.',
                style: reading.articleBody.copyWith(color: AppColors.inkSoft),
              ),
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => ref.invalidate(explanationProvider(query)),
                child: const Text('Try again'),
              ),
            ],
          ),
          data: (value) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              builder(context, value),
              const SizedBox(height: 20),
              Text(
                'Written by AI from the official text, and it can be wrong. '
                'It is not the law or legal advice.',
                style: reading.meta.copyWith(height: 1.5),
              ),
            ],
          ),
        );
  }
}

class _Writing extends StatelessWidget {
  const _Writing();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LinearProgressIndicator(
            minHeight: 2,
            backgroundColor: AppColors.rule,
          ),
          const SizedBox(height: 14),
          Text(
            'Preparing this summary. The first reader waits a few seconds; '
            'everyone after gets it at once.',
            style: Theme.of(context).reading.meta.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}

/// A titled run of text or points. Draws nothing when there is nothing to say.
class ExplanationPart extends StatelessWidget {
  final String? heading;
  final String text;
  final List<String> points;

  const ExplanationPart({
    super.key,
    this.heading,
    this.text = '',
    this.points = const [],
  });

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty && points.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final body = theme.reading.articleBody;
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (heading case final heading?) ...[
            Text(heading, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
          ],
          if (text.isNotEmpty) Text(text, style: body),
          for (final point in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 20,
                    child: Text(
                      '–',
                      style: body.copyWith(color: AppColors.inkMuted),
                    ),
                  ),
                  Expanded(child: Text(point, style: body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
