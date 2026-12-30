import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:indian_constitution/bills/model/bill.dart' show shortDate;
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/ashoka_chakra.dart';
import 'package:indian_constitution/shared/play_link.dart';
import 'package:share_plus/share_plus.dart';

/// A day's result as a picture. It gives away no questions or answers.
class ShareCard extends StatelessWidget {
  final DateTime day;
  final List<bool> marks;
  final int streak;

  const ShareCard({
    super.key,
    required this.day,
    required this.marks,
    required this.streak,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final score = marks.where((m) => m).length;

    // A picture of fixed proportions: the reader's text size scales the whole
    // card to fit rather than breaking its layout.
    return MediaQuery.withNoTextScaling(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          width: 320,
          padding: const EdgeInsets.all(24),
          color: AppColors.surface,
          child: Column(
            children: [
              Row(
                children: [
                  const AshokaChakra(size: 28),
                  const SizedBox(width: 10),
                  Text('ConSoup', style: text.titleLarge),
                  const Spacer(),
                  Text(shortDate(day), style: text.bodySmall),
                ],
              ),
              const SizedBox(height: 14),
              const Row(
                children: [
                  Expanded(child: _Band(AppColors.saffronBright)),
                  Expanded(child: _Band(AppColors.rule)),
                  Expanded(child: _Band(AppColors.seal)),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                '$score of ${marks.length}',
                style: text.displayLarge?.copyWith(color: AppColors.chakra),
              ),
              Text('Daily quiz', style: text.bodyMedium),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final right in marks)
                    Container(
                      width: 34,
                      height: 34,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: right ? AppColors.seal : AppColors.danger,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        right ? Icons.check_rounded : Icons.close_rounded,
                        size: 20,
                        color: AppColors.surface,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                streak == 1 ? '1 day streak' : '$streak day streak',
                style: text.titleLarge?.copyWith(color: AppColors.saffron),
              ),
              const SizedBox(height: 6),
              Text('The Constitution, five at a time', style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _Band extends StatelessWidget {
  final Color color;

  const _Band(this.color);

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: 3, child: ColoredBox(color: color));
}

/// Photographs the card under [plate] and hands it to the share sheet.
Future<void> shareCard(GlobalKey plate, String message) async {
  final boundary =
      plate.currentContext?.findRenderObject() as RenderRepaintBoundary?;
  if (boundary == null) return;
  await WidgetsBinding.instance.endOfFrame;
  final image = await boundary.toImage(pixelRatio: 3);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (data == null) return;
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(data.buffer.asUint8List(), mimeType: 'image/png')],
      fileNameOverrides: const ['consoup-quiz.png'],
      text: '$message\n$playLink',
    ),
  );
}
