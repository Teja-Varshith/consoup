import 'package:flutter/material.dart';
import 'package:indian_constitution/bills/model/bill.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// Muted text that still reads on the navy panels.
const onNavyMuted = Color(0xFFB9C7D6);

/// How far a Bill has got: one bar for each hurdle, filled when cleared.
class BillTrack extends StatelessWidget {
  final Bill bill;

  /// Names and dates under the bars.
  final bool labelled;
  final bool onNavy;

  const BillTrack(
    this.bill, {
    super.key,
    this.labelled = false,
    this.onNavy = false,
  });

  @override
  Widget build(BuildContext context) {
    final meta = Theme.of(context).reading.meta;
    final hurdles = bill.hurdles;
    final cleared = hurdles.where((h) => h.done).length;
    final fill = bill.stage == BillStage.ended
        ? AppColors.danger
        : onNavy
        ? AppColors.saffronBright
        : bill.stage == BillStage.law
        ? AppColors.seal
        : AppColors.saffron;

    return Semantics(
      label: '$cleared of ${hurdles.length} stages done',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, hurdle) in hurdles.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: labelled ? 5 : 3,
                    decoration: BoxDecoration(
                      color: hurdle.done
                          ? fill
                          : onNavy
                          ? const Color(0xFF3B536D)
                          : AppColors.rule,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  if (labelled) ...[
                    const SizedBox(height: 8),
                    Text(
                      hurdle.label,
                      style: meta.copyWith(
                        fontSize: 12,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: hurdle.done ? AppColors.surface : onNavyMuted,
                      ),
                    ),
                    if (hurdle.date case final date?)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          shortDate(date),
                          style: meta.copyWith(
                            fontSize: 11.5,
                            height: 1.25,
                            color: onNavyMuted,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
