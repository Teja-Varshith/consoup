import 'package:flutter/material.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/section_tile.dart';

/// The amendments, in the order they were passed.
///
/// A panel rather than a route: `SectionPanels` keeps all four sections alive
/// inside one `IndexedStack` under the home scroll view, and that hands its
/// children unbounded height. So this has to be intrinsically sized — a
/// [Column], or a list built with `shrinkWrap: true` and
/// `physics: NeverScrollableScrollPhysics()`. Give it a scrollable of its own
/// and the unbounded height it inherits will throw.
///
/// Uses the same [SectionTile] as the Parts and the judgements — number, name,
/// span — with [TileMotif.strata] behind it instead of the rings.
///
/// The list below is **a selection, not the set**: the well-known amendments,
/// enough to build the screen against. All hundred-odd of them are a dataset,
/// and belong in a repository and provider of their own before this ships.
class AmendmentsScreen extends StatelessWidget {
  const AmendmentsScreen({super.key});

  /// The Amendments section's own hue, the one the dial shows its name in.
  static const _accent = AppColors.saffron;

  /// (number, year, what it did)
  static const _selection = <(String, String, String)>[
    ('1', '1951', 'Reasonable restrictions on speech, and the Ninth Schedule'),
    ('7', '1956', 'States reorganised on linguistic lines; Part VII repealed'),
    ('42', '1976', 'Fundamental Duties, and three words into the Preamble'),
    ('44', '1978', 'Much of the 42nd undone; property ceases to be a right'),
    ('52', '1985', 'Defection made a ground for disqualification'),
    ('61', '1989', 'Voting age lowered from twenty-one to eighteen'),
    ('73', '1992', 'Panchayats given constitutional standing'),
    ('74', '1992', 'Municipalities given constitutional standing'),
    ('86', '2002', 'Education made a fundamental right'),
    ('101', '2016', 'The Goods and Services Tax'),
    ('106', '2023', 'A third of legislative seats reserved for women'),
  ];

  /// '1st', '42nd', '106th'.
  static String _ordinal(String number) {
    final n = int.tryParse(number);
    if (n == null) return number;
    if (n % 100 >= 11 && n % 100 <= 13) return '${n}th';
    return switch (n % 10) {
      1 => '${n}st',
      2 => '${n}nd',
      3 => '${n}rd',
      _ => '${n}th',
    };
  }

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('What changed, and when', style: reading.articleTitle),
          const SizedBox(height: 9),
          Container(
            height: 2,
            width: 34,
            color: _accent.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 14),
          Text(
            'Every amendment alters the text itself. These are the ones that '
            'altered it most.',
            style: reading.articleLead.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 22),

          for (final (number, year, change) in _selection)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SectionTile(
                badge: number,
                title: change,
                subtitle: '${_ordinal(number)} Amendment · $year',
                accent: _accent,
                motif: TileMotif.strata,
              ),
            ),
        ],
      ),
    );
  }
}
