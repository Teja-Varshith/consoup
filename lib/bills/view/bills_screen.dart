import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/bills/model/bill.dart';
import 'package:indian_constitution/ai/explanation.dart';
import 'package:indian_constitution/bills/repository/bill_repository.dart';
import 'package:indian_constitution/bills/view/bill_track.dart';
import 'package:indian_constitution/home/view/app_bottom_nav.dart';
import 'package:indian_constitution/routes.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/section_tile.dart';

Color stageColor(BillStage stage) => switch (stage) {
  BillStage.law => AppColors.seal,
  BillStage.ended => AppColors.danger,
  BillStage.introduced => AppColors.inkSoft,
  _ => AppColors.saffron,
};

/// Every Bill before Parliament, newest first.
class BillsScreen extends ConsumerStatefulWidget {
  const BillsScreen({super.key});

  @override
  ConsumerState<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends ConsumerState<BillsScreen> {
  late BillQuery _query = ref.read(billsProvider.notifier).query;
  late final _field = TextEditingController(text: _query.text);
  Timer? _typing;

  @override
  void dispose() {
    _typing?.cancel();
    _field.dispose();
    super.dispose();
  }

  void _ask(BillQuery query) {
    _typing?.cancel();
    setState(() => _query = query);
    ref.read(billsProvider.notifier).show(query);
  }

  void _typed(String text) {
    _typing?.cancel();
    _typing = Timer(
      const Duration(milliseconds: 500),
      () => _ask(_query.copyWith(text: text)),
    );
  }

  bool _onScroll(ScrollNotification note) {
    if (note.metrics.extentAfter < 500) {
      ref.read(billsProvider.notifier).more();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final list = ref.watch(billsProvider);
    final notes = ref.watch(billNotesProvider).value ?? const {};

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(title: const Text('Bills in Parliament')),
      bottomNavigationBar: const AppBottomNav(current: AppDestination.bills),
      body: RefreshIndicator(
        onRefresh: () => ref.read(billsProvider.notifier).refresh(),
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
                sliver: SliverList.list(
                  children: [
                    TextField(
                      controller: _field,
                      onChanged: _typed,
                      textInputAction: TextInputAction.search,
                      style: theme.textTheme.bodyLarge,
                      decoration: const InputDecoration(
                        hintText: 'Search Bills by name',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          label: const Text('Became law'),
                          selected: _query.lawsOnly,
                          showCheckmark: false,
                          onSelected: (on) =>
                              _ask(_query.copyWith(lawsOnly: on)),
                        ),
                        FilterChip(
                          label: const Text('Private members’ Bills'),
                          selected: _query.privateMembers,
                          showCheckmark: false,
                          onSelected: (on) =>
                              _ask(_query.copyWith(privateMembers: on)),
                        ),
                      ],
                    ),
                    if (list.value?.savedAt case final savedAt?)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          'You are offline. This list was saved on '
                          '${shortDate(savedAt)}.',
                          style: theme.reading.meta.copyWith(
                            color: AppColors.danger,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (_query.isDefault)
                if (_latestLaw(list.value?.bills, notes) case final law?)
                  SliverToBoxAdapter(child: _Featured(law, notes[law.key]!)),
              list.when(
                loading: () => const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Parliament’s Bill register could not be reached. '
                          'Check your connection and try again.',
                          textAlign: TextAlign.center,
                          style: theme.reading.articleBody,
                        ),
                        TextButton(
                          onPressed: () => _ask(_query.copyWith()),
                          child: const Text('Try again'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (value) => value.bills.isEmpty
                    ? SliverPadding(
                        padding: const EdgeInsets.all(24),
                        sliver: SliverToBoxAdapter(
                          child: Text(
                            'No Bills match that.',
                            style: theme.reading.articleBody,
                          ),
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        sliver: SliverList.builder(
                          itemCount: value.bills.length,
                          itemBuilder: (_, i) {
                            final bill = value.bills[i];
                            final month = _month(bill.introduced);
                            final starts =
                                i == 0 ||
                                month != _month(value.bills[i - 1].introduced);
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (starts && month != null)
                                  ListHeading('Introduced in $month'),
                                _BillRow(bill, notes[bill.key]),
                              ],
                            );
                          },
                        ),
                      ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 72,
                  child: list.value?.loadingMore ?? false
                      ? const Center(child: CircularProgressIndicator())
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];

String? _month(DateTime? d) =>
    d == null ? null : '${_monthNames[d.month - 1]} ${d.year}';

/// The newest law we can explain.
Bill? _latestLaw(List<Bill>? bills, Map<String, Explanation> notes) {
  Bill? best;
  for (final bill in bills ?? const <Bill>[]) {
    final signed = bill.assented;
    if (signed == null || notes[bill.key] == null) continue;
    if (best == null || signed.isAfter(best.assented!)) best = bill;
  }
  return best;
}

void _open(BuildContext context, Bill bill) =>
    context.push(AppRoute.billPath(bill.key), extra: bill);

class _Featured extends StatelessWidget {
  final Bill bill;
  final Explanation note;

  const _Featured(this.bill, this.note);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Material(
        color: AppColors.chakraDeep,
        child: InkWell(
          onTap: () => _open(context, bill),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Latest law: ${note.text('topic').toLowerCase()}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.saffronBright,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  note.text('short'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: AppColors.surface,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  bill.title,
                  style: theme.reading.meta.copyWith(color: onNavyMuted),
                ),
                const SizedBox(height: 22),
                BillTrack(bill, labelled: true, onNavy: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// What the Bill does in one line, with its official name beneath. A Bill
/// nobody has explained yet goes by its official name alone.
class _BillRow extends StatelessWidget {
  final Bill bill;
  final Explanation? note;

  const _BillRow(this.bill, this.note);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final moved = bill.lastMoved;
    final note = this.note;
    return InkWell(
      onTap: () => _open(context, bill),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.rule)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (note != null) ...[
              Text(
                note.text('topic'),
                style: theme.reading.meta.copyWith(
                  color: AppColors.chakra,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              note?.text('short') ?? bill.title,
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 18),
            ),
            if (note != null) ...[
              const SizedBox(height: 5),
              Text(bill.title, style: theme.reading.meta),
            ],
            const SizedBox(height: 14),
            BillTrack(bill),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: bill.stageLabel,
                    style: TextStyle(
                      color: stageColor(bill.stage),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (moved != null) TextSpan(text: ', ${shortDate(moved)}'),
                ],
              ),
              style: theme.reading.meta,
            ),
          ],
        ),
      ),
    );
  }
}
