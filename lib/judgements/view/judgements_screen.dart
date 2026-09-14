import 'package:flutter/material.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/section_tile.dart';

/// The landmark cases, and the reading of the Constitution each one settled.
///
/// A panel rather than a route: `SectionPanels` keeps all four sections alive
/// inside one `IndexedStack` under the home scroll view, and that hands its
/// children unbounded height. So this has to be intrinsically sized — a
/// [Column], or a list built with `shrinkWrap: true` and
/// `physics: NeverScrollableScrollPhysics()`. Give it a scrollable of its own
/// and the unbounded height it inherits will throw.
///
/// Uses the same [SectionTile] as the Parts and the amendments, with
/// [TileMotif.colonnade] behind it and the year as the badge — a case is known
/// by its year far more than by any number.
///
/// The list below is **a selection, not the set**: the cases nobody would leave
/// out, enough to build the screen against. The full body of constitutional
/// judgements is a dataset, and belongs in a repository and provider of its own.
class JudgementsScreen extends StatelessWidget {
  const JudgementsScreen({super.key});

  /// The Judgements section's own hue, the one the dial shows its name in.
  static const _accent = Color(0xFF0F5B57);

  /// (year, case, what it settled)
  static const _selection = <(String, String, String)>[
    (
      '1973',
      'Kesavananda Bharati v. State of Kerala',
      'Parliament may amend, but not the basic structure',
    ),
    (
      '1978',
      'Maneka Gandhi v. Union of India',
      'Article 21 read to mean a fair procedure, not any procedure',
    ),
    (
      '1980',
      'Minerva Mills v. Union of India',
      'The 42nd Amendment cut back where it went too far',
    ),
    (
      '1994',
      'S. R. Bommai v. Union of India',
      "President's rule made reviewable by the courts",
    ),
    (
      '1997',
      'Vishaka v. State of Rajasthan',
      'Harassment at work addressed where no law yet did',
    ),
    (
      '2007',
      'I. R. Coelho v. State of Tamil Nadu',
      'The Ninth Schedule brought within basic structure review',
    ),
    (
      '2017',
      'K. S. Puttaswamy v. Union of India',
      'Privacy held to be a fundamental right',
    ),
    (
      '2018',
      'Navtej Singh Johar v. Union of India',
      'Consensual same-sex relations decriminalised',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('The cases that shaped the text', style: reading.articleTitle),
          const SizedBox(height: 9),
          Container(
            height: 2,
            width: 34,
            color: _accent.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 14),
          Text(
            'The Constitution says what the Supreme Court has held it to say. '
            'These are the judgements that settled the most of it.',
            style: reading.articleLead.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 22),

          for (final (year, name, holding) in _selection)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SectionTile(
                badge: year,
                title: name,
                subtitle: holding,
                accent: _accent,
                motif: TileMotif.colonnade,
              ),
            ),
        ],
      ),
    );
  }
}
