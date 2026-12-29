import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/reading/reading_scale.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// The Preamble: what it means first, the words themselves one tap away.
///
/// It is a single 1949 sentence, and readers told us they could not follow it.
/// So the screen opens on the meaning, phrase by phrase.
///
/// A panel rather than a route: `SectionPanels` keeps all four sections alive
/// under the home scroll view, which hands its children unbounded height. So
/// this has to be intrinsically sized, with no scrollable of its own.
class PreambleScreen extends StatefulWidget {
  const PreambleScreen({super.key});

  @override
  State<PreambleScreen> createState() => _PreambleScreenState();
}

class _PreambleScreenState extends State<PreambleScreen> {
  bool _original = false;

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    return Scaled(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('The Preamble', style: reading.articleTitle),
            const SizedBox(height: 8),
            Text(
              'The opening promise of the Constitution, in one sentence.',
              style: reading.articleLead.copyWith(fontSize: 17),
            ),
            const SizedBox(height: 18),
            _Switch(
              left: 'Simple meaning',
              right: 'Original text',
              rightSelected: _original,
              onChanged: (value) => setState(() => _original = value),
            ),
            const SizedBox(height: 28),
            if (_original) const _Original() else const _Meaning(),
          ],
        ),
      ),
    );
  }
}

/// Two views of one text, side by side.
class _Switch extends StatelessWidget {
  final String left;
  final String right;
  final bool rightSelected;
  final ValueChanged<bool> onChanged;

  const _Switch({
    required this.left,
    required this.right,
    required this.rightSelected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.rule),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              alignment: rightSelected
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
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
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                _segment(context, left, value: false),
                _segment(context, right, value: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _segment(BuildContext context, String label, {required bool value}) {
    final selected = value == rightSelected;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (selected) return;
            HapticFeedback.lightImpact();
            onChanged(value);
          },
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 14,
                    color: selected ? AppColors.chakra : AppColors.inkMuted,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One word or phrase of the Preamble and what it means.
///
/// The meanings are ours, not official. [article] is where the Constitution
/// goes on to act on the idea.
typedef _Idea = ({
  String word,
  String? quote,
  String meaning,
  String? article,
  bool added,
});

const _country = <_Idea>[
  (
    word: 'Sovereign',
    quote: null,
    meaning: 'India makes its own decisions. No other country rules over it.',
    article: null,
    added: false,
  ),
  (
    word: 'Socialist',
    quote: null,
    meaning:
        'The government should work to close the gap between rich and '
        'poor.',
    article: '39',
    added: true,
  ),
  (
    word: 'Secular',
    quote: null,
    meaning:
        'India has no official religion. People of every faith, or none, '
        'are equal.',
    article: '25',
    added: true,
  ),
  (
    word: 'Democratic',
    quote: null,
    meaning: 'The people choose their government by voting.',
    article: '326',
    added: false,
  ),
  (
    word: 'Republic',
    quote: null,
    meaning: 'The head of the country is elected. There is no king or queen.',
    article: '54',
    added: false,
  ),
];

const _promises = <_Idea>[
  (
    word: 'Justice',
    quote: 'social, economic and political',
    meaning:
        'Everyone should be treated fairly in society, in earning a '
        'living and in politics.',
    article: '38',
    added: false,
  ),
  (
    word: 'Liberty',
    quote: 'of thought, expression, belief, faith and worship',
    meaning:
        'You can think, speak and follow your religion freely, within '
        'the law.',
    article: '19',
    added: false,
  ),
  (
    word: 'Equality',
    quote: 'of status and of opportunity',
    meaning:
        'Nobody is born above anyone else, and everyone should get a '
        'fair chance.',
    article: '14',
    added: false,
  ),
  (
    word: 'Fraternity',
    quote:
        'assuring the dignity of the individual and the unity and '
        'integrity of the Nation',
    meaning:
        'We treat each other as one family. Every person is respected '
        'and the country stays together.',
    article: '51A',
    added: false,
  ),
];

class _Meaning extends StatelessWidget {
  const _Meaning();

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Heading('Who made it?'),
        const SizedBox(height: 16),
        Text(
          '“We, the people of India”',
          style: reading.pullQuote.copyWith(fontSize: 22, height: 1.3),
        ),
        const SizedBox(height: 8),
        Text(
          'We did. The Constitution gets its power from the people, not from '
          'a king or a foreign ruler.',
          style: reading.articleBody,
        ),
        const SizedBox(height: 34),
        const _Heading('What kind of country is India?'),
        for (final idea in _country) _IdeaRow(idea),
        const SizedBox(height: 34),
        const _Heading('What is every citizen promised?'),
        for (final idea in _promises) _IdeaRow(idea),
        const SizedBox(height: 34),
        const _Heading('Good to know'),
        const _Answer(
          'When did it start?',
          'It was adopted on 26 November 1949. The Constitution took full '
              'effect on 26 January 1950, which is why we celebrate Republic '
              'Day.',
        ),
        const _Answer(
          'Can I go to court over it?',
          'Not on the Preamble alone. Judges use it to understand the rest of '
              'the Constitution.',
        ),
        const _Answer(
          'Has it ever changed?',
          'Once. In 1976 the 42nd Amendment added “socialist”, “secular” and '
              '“and integrity”.',
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;
  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.only(bottom: 10),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.ink, width: 1.4)),
    ),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    ),
  );
}

class _IdeaRow extends StatelessWidget {
  final _Idea idea;
  const _IdeaRow(this.idea);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final article = idea.article;

    return InkWell(
      onTap: article == null
          ? null
          : () => context.push(AppRoute.articlePath(article)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.rule)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  idea.word,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppColors.chakra,
                  ),
                ),
                if (idea.added)
                  Text(
                    'Added in 1976',
                    style: theme.reading.meta.copyWith(
                      color: AppColors.saffron,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            if (idea.quote case final quote?)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('“$quote”', style: theme.reading.meta),
              ),
            const SizedBox(height: 6),
            Text(
              idea.meaning,
              style: theme.reading.articleBody.copyWith(height: 1.5),
            ),
            if (article != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'See Article $article',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.seal,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  final String question;
  final String answer;
  const _Answer(this.question, this.answer);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(question, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          answer,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: AppColors.inkSoft),
        ),
      ],
    ),
  );
}

/// The words themselves, as they stand and as first adopted.
class _Original extends StatefulWidget {
  const _Original();

  @override
  State<_Original> createState() => _OriginalState();
}

class _OriginalState extends State<_Original> {
  /// Opens on the text in force, not the historical one.
  bool _amended = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Switching reflows the opening clause; animating the height keeps the
        // change legible as an edit to one passage.
        ClipRect(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _PreambleText(amended: _amended),
          ),
        ),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 14),
        Text(
          _amended
              ? 'The words in orange were added in 1976.'
              : 'This is how it read when it was adopted in 1949.',
          style: Theme.of(context).reading.meta,
        ),
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: () => setState(() => _amended = !_amended),
          child: Text(_amended ? 'Show the 1949 version' : 'Show today’s text'),
        ),
      ],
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
