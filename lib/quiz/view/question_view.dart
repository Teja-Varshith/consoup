import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/quiz/model/quiz.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// One question and its four options.
///
/// With [reveal] set it marks the right answer and the chosen one, and shows
/// where the answer comes from.
class QuestionView extends StatelessWidget {
  final Question question;
  final int? picked;
  final bool reveal;
  final ValueChanged<int>? onPick;

  const QuestionView({
    super.key,
    required this.question,
    required this.picked,
    required this.reveal,
    this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(question.question, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 20),
        for (final (i, option) in question.options.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Option(
              letter: 'ABCD'[i],
              text: option,
              chosen: picked == i,
              mark: !reveal
                  ? null
                  : i == question.answer
                  ? true
                  : picked == i
                  ? false
                  : null,
              onTap: onPick == null ? null : () => onPick!(i),
            ),
          ),
        if (reveal) SourceNote(question),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  final String letter;
  final String text;
  final bool chosen;

  /// True for the right answer, false for a wrong choice, null otherwise.
  final bool? mark;
  final VoidCallback? onTap;

  const _Option({
    required this.letter,
    required this.text,
    required this.chosen,
    required this.mark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme;
    final color = switch (mark) {
      true => AppColors.seal,
      false => AppColors.danger,
      null => chosen ? AppColors.chakra : AppColors.rule,
    };
    final filled = mark != null || chosen;

    return Semantics(
      button: true,
      selected: chosen,
      // Colour and icon say it to the eye; this says it aloud.
      value: switch (mark) {
        true => 'Right answer',
        false => 'Wrong answer',
        null => null,
      },
      child: Material(
        color: filled
            ? Color.alphaBlend(color.withValues(alpha: 0.08), AppColors.surface)
            : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color, width: filled ? 1.6 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  letter,
                  style: style.titleMedium?.copyWith(
                    color: filled ? color : AppColors.inkMuted,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    text,
                    style: style.bodyLarge?.copyWith(height: 1.4),
                  ),
                ),
                if (mark case final right?) ...[
                  const SizedBox(width: 8),
                  Icon(
                    right ? Icons.check_rounded : Icons.close_rounded,
                    size: 20,
                    color: color,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The words the answer rests on, and the way to read them in place.
class SourceNote extends StatelessWidget {
  final Question question;

  const SourceNote(this.question, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final number = question.sourceNumber;
    final path = switch (question.source[0]) {
      'S' => AppRoute.schedulePath(int.parse(number)),
      'M' => AppRoute.amendmentPath(int.parse(number)),
      // The Preamble lives on the home screen, not on an article page.
      _ => number == '0' ? null : AppRoute.articlePath(number),
    };

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.only(left: 16),
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: AppColors.chakra, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            // An amendment's words here are the app's own summary of it, not
            // the text of the Act.
            question.source[0] == 'M'
                ? 'Source: ${question.sourceLabel}, as summarised in the app'
                : 'Source: ${question.sourceLabel}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: AppColors.chakra,
            ),
          ),
          const SizedBox(height: 4),
          Text('“${question.quote}”', style: theme.reading.pullQuote),
          if (path != null)
            TextButton(
              onPressed: () => context.push(path),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
              ),
              child: Text('Read ${question.sourceLabel}'),
            ),
        ],
      ),
    );
  }
}
