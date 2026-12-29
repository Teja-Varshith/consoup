import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/ai/explanation.dart';
import 'package:indian_constitution/ai/explanation_view.dart';
import 'package:indian_constitution/bills/model/bill.dart';
import 'package:indian_constitution/bills/repository/bill_repository.dart';
import 'package:indian_constitution/bills/view/bill_track.dart';
import 'package:indian_constitution/reading/reading_scale.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/official_source.dart';
import 'package:indian_constitution/shared/play_link.dart';
import 'package:indian_constitution/shared/section_tile.dart';
import 'package:share_plus/share_plus.dart';

/// One Bill: what it would do, whom it touches, what was said about it, and
/// where it has got to.
class BillScreen extends ConsumerStatefulWidget {
  final Bill bill;

  const BillScreen({super.key, required this.bill});

  @override
  ConsumerState<BillScreen> createState() => _BillScreenState();
}

class _BillScreenState extends ConsumerState<BillScreen> {
  /// Asked for, not fetched on opening: it means reading a day's whole record.
  bool _debate = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bill = widget.bill;
    final connected = ref.watch(explanationRepositoryProvider).isConnected;
    final notes = ref.watch(billNotesProvider);
    final hasText = bill.introducedPdf != null || bill.passedPdf != null;

    final bundled = notes.value?[bill.key];
    // The text may have changed since the bundled note was written.
    final outdated = bundled != null && bundled.text('text') != bill.textStage;
    final note = outdated && connected ? null : bundled;
    final debate = note?.part('debate');

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        shape: const Border(),
        backgroundColor: AppColors.chakraDeep,
        foregroundColor: AppColors.surface,
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
        ),
        actions: [
          const TextSizeButton(),
          IconButton(
            icon: const Icon(Iconsax.share_copy),
            tooltip: 'Share',
            onPressed: () => SharePlus.instance.share(
              ShareParams(
                text: [
                  if (note != null) note.text('short'),
                  '${bill.title}\n${bill.stageLabel}',
                  'Read it in plain words on ConSoup: $playLink',
                ].join('\n\n'),
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Scaled(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 48),
          children: [
            _Header(bill, note),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (note != null) ...[
                    _Explained(note),
                    const SizedBox(height: 18),
                    Text(
                      '${outdated ? 'This describes the Bill as introduced; '
                                'the version that passed may differ. ' : ''}'
                      'Written by AI from the official text, and it can be '
                      'wrong. It is not the law or legal advice.',
                      style: theme.reading.meta.copyWith(height: 1.5),
                    ),
                  ] else if (connected && hasText) ...[
                    const SizedBox(height: 24),
                    ExplanationView(
                      query: ExplanationKey.bill(bill),
                      builder: (_, it) => _Explained(it),
                    ),
                  ] else if (notes.hasValue)
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Text(
                        'We have not explained this Bill yet. The official '
                        'text is below.',
                        style: theme.reading.articleBody,
                      ),
                    ),
                  const ListHeading('What happens next'),
                  const SizedBox(height: 14),
                  Text(bill.next, style: theme.reading.articleBody),
                  if (debate != null) ...[
                    const ListHeading('What MPs said'),
                    const SizedBox(height: 14),
                    _Debate(debate),
                  ] else if (connected && bill.passedLokSabha != null) ...[
                    const ListHeading('What MPs said'),
                    const SizedBox(height: 14),
                    if (!_debate)
                      OutlinedButton(
                        onPressed: () => setState(() => _debate = true),
                        child: const Text('Summarise the debate'),
                      )
                    else
                      ExplanationView(
                        query: ExplanationKey.debate(bill),
                        builder: (context, it) => _Debate(it),
                      ),
                  ],
                  const ListHeading('Read it yourself'),
                  for (final (label, uri) in [
                    ('Bill as introduced', bill.introducedPdf),
                    ('Bill as passed', bill.passedPdf),
                    ('Committee report', bill.reportPdf),
                    ('Act in the Gazette', bill.gazettePdf),
                  ])
                    if (uri != null) _Document(label, uri),
                  const SizedBox(height: 16),
                  Text(
                    [
                      if (bill.ministry.isNotEmpty)
                        'Ministry: ${bill.ministry}.',
                      if (bill.introducedBy case final by?) 'Brought by $by.',
                      'Status and documents are from sansad.in, the website of '
                          'the Parliament of India. ConSoup is not a '
                          'government app.',
                    ].join(' '),
                    style: theme.reading.meta.copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final Bill bill;
  final Explanation? note;

  const _Header(this.bill, this.note);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = this.note;
    return Container(
      color: AppColors.chakraDeep,
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [?note?.text('topic'), bill.stageLabel].join(' · '),
            style: theme.textTheme.titleSmall?.copyWith(
              color: AppColors.saffronBright,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            note?.text('short') ?? bill.title,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontSize: 25,
              color: AppColors.surface,
            ),
          ),
          if (note != null) ...[
            const SizedBox(height: 12),
            Text(
              bill.title,
              style: theme.reading.meta.copyWith(
                color: onNavyMuted,
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 26),
          BillTrack(bill, labelled: true, onNavy: true),
        ],
      ),
    );
  }
}

class _Explained extends StatelessWidget {
  final Explanation it;

  const _Explained(this.it);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = theme.reading.articleBody;
    final changes = it.list('changes');
    final affects = it.list('affects');
    final impact = it.text('impact');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 26),
        Text(
          it.summary,
          style: theme.reading.articleLead.copyWith(color: AppColors.ink),
        ),
        if (changes.isNotEmpty) ...[
          const ListHeading('What changes'),
          for (final (i, change) in changes.indexed)
            _Ruled(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 36,
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: AppColors.saffron,
                      ),
                    ),
                  ),
                  Expanded(child: Text(change, style: body)),
                ],
              ),
            ),
        ],
        if (affects.isNotEmpty) ...[
          const ListHeading('Who it affects'),
          for (final line in affects) _Ruled(child: _Affected(line)),
        ],
        if (impact.isNotEmpty) ...[
          const ListHeading('What it means in practice'),
          const SizedBox(height: 14),
          Text(impact, style: body),
        ],
      ],
    );
  }
}

/// 'Drivers: fewer checks' set as a name with its line beneath.
class _Affected extends StatelessWidget {
  final String line;

  const _Affected(this.line);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final body = theme.reading.articleBody.copyWith(height: 1.5);
    final colon = line.indexOf(': ');
    if (colon < 0) return Text(line, style: body);
    final how = line.substring(colon + 2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          line.substring(0, colon),
          style: theme.textTheme.titleMedium?.copyWith(color: AppColors.chakra),
        ),
        const SizedBox(height: 3),
        Text(how[0].toUpperCase() + how.substring(1), style: body),
      ],
    );
  }
}

class _Ruled extends StatelessWidget {
  final Widget child;

  const _Ruled({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.rule)),
    ),
    child: child,
  );
}

class _Debate extends StatelessWidget {
  final Explanation it;

  const _Debate(this.it);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final source = Uri.tryParse(it.text('sourceUrl'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(it.summary, style: theme.reading.articleBody),
        _Side('In favour', it.list('support'), AppColors.seal),
        _Side('Concerns', it.list('concerns'), AppColors.danger),
        if (it.text('reply') case final reply when reply.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: ExplanationPart(
              heading: 'The government’s reply',
              text: reply,
            ),
          ),
        const SizedBox(height: 18),
        Text(
          'From parts of the Lok Sabha record in English. Speeches in Hindi '
          'and other languages are not included, so some views are missing.',
          style: theme.reading.meta.copyWith(height: 1.5),
        ),
        if (source != null && source.host == 'sansad.in')
          _Document('Full record of the day', source),
      ],
    );
  }
}

/// One side of the argument, marked down its edge in its own colour.
class _Side extends StatelessWidget {
  final String name;
  final List<String> points;
  final Color color;

  const _Side(this.name, this.points, this.color);

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 22),
      padding: const EdgeInsets.only(left: 16),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: color, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: theme.textTheme.titleLarge?.copyWith(color: color)),
          for (final point in points)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                point,
                style: theme.reading.articleBody.copyWith(height: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

class _Document extends StatelessWidget {
  final String label;
  final Uri uri;

  const _Document(this.label, this.uri);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => OfficialSource.open(context, uri),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.rule)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
            ),
            const Icon(Iconsax.export_3, size: 18, color: AppColors.inkSoft),
          ],
        ),
      ),
    );
  }
}
