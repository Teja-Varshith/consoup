import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// The Preamble, in both of the versions it has had.
///
/// A panel rather than a route: `SectionPanels` keeps all four sections alive
/// inside one `IndexedStack` under the home scroll view, and that hands its
/// children unbounded height. So this has to be intrinsically sized — a
/// [Column], or a shrink-wrapped list. Give it a scrollable of its own and the
/// unbounded height it inherits will throw.
///
/// It has been amended exactly once, by the 42nd Amendment in 1976, which put
/// SOCIALIST and SECULAR into the description of the republic and "and
/// integrity" into the promise of fraternity. Three words, and they are the
/// reason this screen has a switch on it.
class PreambleScreen extends StatefulWidget {
  const PreambleScreen({super.key});

  @override
  State<PreambleScreen> createState() => _PreambleScreenState();
}

class _PreambleScreenState extends State<PreambleScreen> {
  /// Opens on the text in force, not the historical one — the 1949 version is
  /// the thing you go and look at, not the thing you land on.
  bool _amended = true;

  void _select(bool amended) {
    if (amended == _amended) return;
    HapticFeedback.lightImpact();
    setState(() => _amended = amended);
  }

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('We, the people', style: reading.articleTitle),
          const SizedBox(height: 9),
          // The same short rule the dial's placard carries under a section
          // name, so the page below reads as a continuation of it.
          Container(
            height: 2,
            width: 34,
            color: AppColors.chakra.withValues(alpha: 0.45),
          ),
          const SizedBox(height: 20),

          _VersionSwitch(amended: _amended, onChanged: _select),
          const SizedBox(height: 12),
          Text(
            _amended
                ? 'The text in force. Amended once in its life, by the 42nd '
                      'Amendment of 1976 — the words it added are marked.'
                : 'The text as the Constituent Assembly adopted it, on the '
                      'twenty-sixth of November 1949.',
            style: reading.meta.copyWith(height: 1.5),
          ),
          const SizedBox(height: 24),

          // Switching versions reflows the opening clause, so the height moves.
          // Animating it keeps the change legible as an edit to one passage
          // rather than the whole page jumping.
          ClipRect(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _PreambleText(amended: _amended),
            ),
          ),

          const SizedBox(height: 30),
          const _SummaryCard(),
        ],
      ),
    );
  }
}

/// Which version of the text is showing: two words, a sliding thumb.
///
/// A segmented control rather than a [Switch], because neither version is the
/// "on" one — 1949 is not the Preamble turned off.
class _VersionSwitch extends StatelessWidget {
  final bool amended;
  final ValueChanged<bool> onChanged;

  const _VersionSwitch({required this.amended, required this.onChanged});

  static const _height = 42.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.rule),
      ),
      child: Stack(
        children: [
          // The thumb, behind the labels: a card sliding under the one you
          // picked rather than a highlight painted over it.
          Positioned.fill(
            child: AnimatedAlign(
              alignment: amended ? Alignment.centerRight : Alignment.centerLeft,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.ruleStrong),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A5A4B32),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                _segment(
                  context,
                  label: '1949',
                  selected: !amended,
                  value: false,
                ),
                _segment(
                  context,
                  label: '1976',
                  selected: amended,
                  value: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _segment(
    BuildContext context, {
    required String label,
    required bool selected,
    required bool value,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(value),
        child: Center(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 14,
              color: selected ? AppColors.chakra : AppColors.inkMuted,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// A run of the Preamble set in one style.
///
/// The two versions are held as one text rather than two, so they cannot drift
/// apart and the marks that show what 1976 changed do not have to be worked out
/// a second time: the 1949 reading is every fragment that is not an
/// [inserted] one, and the current reading is all of them.
class _Fragment {
  final String text;

  /// Put there by the 42nd Amendment, 1976. Shown only in the current version,
  /// and marked when it is.
  final bool inserted;

  /// One of the words the Preamble sets in capitals — the character of the
  /// republic, and the four things it must secure.
  final bool keyword;

  const _Fragment(this.text, {this.inserted = false, this.keyword = false});

  TextStyle styleOn(TextStyle base) {
    if (inserted) {
      return base.copyWith(
        color: AppColors.saffron,
        fontWeight: FontWeight.w700,
        decoration: TextDecoration.underline,
        decorationColor: AppColors.saffron.withValues(alpha: 0.4),
        decorationThickness: 2,
      );
    }
    if (keyword) {
      return base.copyWith(
        color: AppColors.chakra,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.15,
      );
    }
    return base;
  }
}

/// A clause, laid out the way the enrolled text lays it out.
class _Clause {
  final List<_Fragment> fragments;

  /// The four guarantees stand apart from the prose either side of them, so
  /// they are indented and given a rule down their left edge.
  final bool inset;

  /// The attestation at the end — the same size as the body, but in a softer
  /// ink: it records the adoption rather than declaring anything.
  final bool attestation;

  /// Space below this clause.
  final double gap;

  const _Clause(
    this.fragments, {
    this.inset = false,
    this.attestation = false,
    this.gap = 16,
  });
}

const _preamble = <_Clause>[
  _Clause([
    _Fragment('WE, THE PEOPLE OF INDIA,', keyword: true),
    _Fragment(' having solemnly resolved to constitute India into a '),
    _Fragment('SOVEREIGN ', keyword: true),
    _Fragment('SOCIALIST SECULAR ', inserted: true),
    _Fragment('DEMOCRATIC REPUBLIC', keyword: true),
    _Fragment(' and to secure to all its citizens:'),
  ], gap: 18),

  _Clause(
    [
      _Fragment('JUSTICE', keyword: true),
      _Fragment(', social, economic and political;'),
    ],
    inset: true,
    gap: 11,
  ),
  _Clause(
    [
      _Fragment('LIBERTY', keyword: true),
      _Fragment(' of thought, expression, belief, faith and worship;'),
    ],
    inset: true,
    gap: 11,
  ),
  _Clause(
    [
      _Fragment('EQUALITY', keyword: true),
      _Fragment(' of status and of opportunity;'),
    ],
    inset: true,
    gap: 16,
  ),

  _Clause([_Fragment('and to promote among them all')], gap: 16),

  _Clause(
    [
      _Fragment('FRATERNITY', keyword: true),
      _Fragment(' assuring the dignity of the individual and the unity '),
      _Fragment('and integrity ', inserted: true),
      _Fragment('of the Nation;'),
    ],
    inset: true,
    gap: 22,
  ),

  _Clause(
    [
      _Fragment(
        'IN OUR CONSTITUENT ASSEMBLY this twenty-sixth day of November, 1949, '
        'do HEREBY ADOPT, ENACT AND GIVE TO OURSELVES THIS CONSTITUTION.',
      ),
    ],
    attestation: true,
    gap: 0,
  ),
];

class _PreambleText extends StatelessWidget {
  final bool amended;

  const _PreambleText({required this.amended});

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final clause in _preamble)
          Padding(
            padding: EdgeInsets.only(bottom: clause.gap),
            child: clause.inset
                ? Container(
                    padding: const EdgeInsets.only(left: 15),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: AppColors.chakra.withValues(alpha: 0.22),
                          width: 2,
                        ),
                      ),
                    ),
                    child: _clauseText(clause, reading),
                  )
                : _clauseText(clause, reading),
          ),
      ],
    );
  }

  Widget _clauseText(_Clause clause, AppReadingTheme reading) {
    final base = clause.attestation
        ? reading.articleBody.copyWith(
            fontSize: 15.5,
            height: 1.6,
            color: AppColors.inkSoft,
          )
        : reading.articleBody;

    return Text.rich(
      TextSpan(
        children: [
          for (final fragment in clause.fragments)
            if (amended || !fragment.inserted)
              TextSpan(text: fragment.text, style: fragment.styleOn(base)),
        ],
      ),
    );
  }
}

/// What the Preamble actually commits the country to, for a reader who wants
/// the sense of it rather than the sentence.
///
/// Closed by default: the text is the point of the screen, and a summary that
/// opens above the fold competes with it.
class _SummaryCard extends StatefulWidget {
  const _SummaryCard();

  @override
  State<_SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends State<_SummaryCard> {
  bool _open = false;

  /// The five words that describe the state the Preamble declares.
  static const _character = <(String, String)>[
    ('Sovereign', 'Answerable to no power outside itself, at home or abroad.'),
    (
      'Socialist',
      'Bound to work down inequality of income, status and opportunity.',
    ),
    (
      'Secular',
      'Holds no religion of its own, and owes every faith the same regard.',
    ),
    (
      'Democratic',
      'Holds its authority from the vote of the people, and only from it.',
    ),
    (
      'Republic',
      'Its head of state is elected for a term, never born to the office.',
    ),
  ];

  /// And the four it must secure to every citizen.
  static const _objectives = <(String, String)>[
    ('Justice', 'Social, economic and political.'),
    ('Liberty', 'Of thought, expression, belief, faith and worship.'),
    ('Equality', 'Of status, and of opportunity.'),
    (
      'Fraternity',
      'The dignity of each person, and the unity and integrity of the nation.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;
    final radius = BorderRadius.circular(14);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: radius,
        border: Border.all(color: AppColors.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _open = !_open);
            },
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
              child: Row(
                children: [
                  const Icon(
                    Icons.subject_rounded,
                    size: 19,
                    color: AppColors.chakra,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      'In plain words',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: const Icon(
                      Icons.expand_more_rounded,
                      size: 22,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Width pinned while the height animates, so opening it does not
          // shudder the card sideways on the first frame.
          ClipRect(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _open
                  ? _body(context, reading)
                  : const SizedBox(width: double.infinity, height: 0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, AppReadingTheme reading) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(color: AppColors.rule, height: 1),
          const SizedBox(height: 16),
          Text(
            'The Preamble is the Constitution’s statement of intent. It '
            'settles who gave the country its Constitution — the people '
            'themselves, not a ruler and not a departing empire — what kind of '
            'state India is to be, and what that state exists to secure.',
            style: reading.articleBody.copyWith(fontSize: 15.5, height: 1.6),
          ),
          const SizedBox(height: 22),
          _group(context, 'The state it declares', _character),
          const SizedBox(height: 20),
          _group(context, 'What it must secure', _objectives),
          const SizedBox(height: 20),
          const Divider(color: AppColors.rule, height: 1),
          const SizedBox(height: 14),
          Text(
            'Adopted 26 November 1949, in force from 26 January 1950. On its '
            'own it cannot be enforced in a court, but the Constitution is read '
            'in its light — and since Kesavananda Bharati (1973) the Preamble '
            'counts as part of the Constitution itself.',
            style: reading.meta.copyWith(height: 1.55),
          ),
        ],
      ),
    );
  }

  Widget _group(
    BuildContext context,
    String label,
    List<(String, String)> entries,
  ) {
    final reading = Theme.of(context).reading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: reading.meta),
        const SizedBox(height: 12),
        for (final (term, gloss) in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 86,
                  child: Text(
                    term,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.chakra,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    gloss,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      height: 1.5,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
