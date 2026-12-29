import 'package:flutter/foundation.dart';

/// How far a Bill has got.
enum BillStage {
  introduced('Introduced'),
  committee('With a committee'),
  passedOne('Passed by one House'),
  passedBoth('Passed by Parliament'),
  law('Became law'),
  ended('Did not pass');

  final String label;
  const BillStage(this.label);
}

/// A step a Bill has taken, or has yet to.
typedef BillStep = ({String label, DateTime? date, bool done});

/// One Bill, as Parliament's own register records it.
@immutable
class Bill {
  final String number;
  final int year;
  final String title;
  final String ministry;
  final String category;
  final bool privateMember;
  final String? introducedBy;
  final bool startedInRajyaSabha;
  final DateTime? introduced;
  final DateTime? passedLokSabha;
  final DateTime? passedRajyaSabha;
  final DateTime? toCommittee;
  final DateTime? committeeReport;
  final DateTime? assented;
  final String? _status;
  final Uri? introducedPdf;
  final Uri? passedPdf;
  final Uri? reportPdf;
  final Uri? gazettePdf;

  /// How much the register has filled in; the fuller of two copies is newer.
  final int _filled;

  const Bill._({
    required this.number,
    required this.year,
    required this.title,
    required this.ministry,
    required this.category,
    required this.privateMember,
    required this.introducedBy,
    required this.startedInRajyaSabha,
    required this.introduced,
    required this.passedLokSabha,
    required this.passedRajyaSabha,
    required this.toCommittee,
    required this.committeeReport,
    required this.assented,
    required String? status,
    required this.introducedPdf,
    required this.passedPdf,
    required this.reportPdf,
    required this.gazettePdf,
    required int filled,
  }) : _status = status,
       _filled = filled;

  factory Bill.fromJson(Map<String, dynamic> j) {
    String text(String k) => (j[k] as Object? ?? '').toString().trim();
    String? opt(String k) => text(k).isEmpty ? null : text(k);
    return Bill._(
      number: text('billNumber'),
      year: int.tryParse(text('billYear')) ?? 0,
      title: tidyTitle(text('billName')),
      ministry: tidyTitle(text('ministryName')),
      category: text('billCategory'),
      privateMember: text('billType').toLowerCase().contains('private'),
      introducedBy: opt('billIntroducedBy'),
      startedInRajyaSabha: text(
        'billIntroducedInHouse',
      ).toLowerCase().contains('rajya'),
      introduced: parseDate(opt('billIntroducedDate')),
      passedLokSabha: parseDate(opt('billPassedInLSDate')),
      passedRajyaSabha: parseDate(opt('billPassedInRSDate')),
      toCommittee: parseDate(opt('referredToCommitteeDate')),
      committeeReport: parseDate(opt('reportPresentedDate')),
      assented: parseDate(opt('billAssentedDate')),
      status: opt('status'),
      introducedPdf: _pdf(opt('billIntroducedFile')),
      passedPdf: _pdf(opt('billPassedInBothHousesFile')),
      reportPdf: _pdf(opt('reportFile')),
      gazettePdf: _pdf(opt('billGazettedFile')),
      filled: j.values.where((v) => v != null).length,
    );
  }

  /// Unique where the number is not: each House numbers its own Bills, and
  /// private members' Bills are numbered apart. Matches backend/lib/ids.js.
  String get key =>
      '${startedInRajyaSabha ? 'rs' : 'ls'}-${privateMember ? 'p' : 'g'}'
      '-$year-$number';

  String get house => startedInRajyaSabha ? 'Rajya Sabha' : 'Lok Sabha';

  /// Read off the dates first. The register's own status lags: a Bill the
  /// President signed on 12 December was still "Passed" two weeks later.
  BillStage get stage {
    if (assented != null || _status == 'Assented') return BillStage.law;
    if (const {
      'Withdrawn',
      'Negatived',
      'Removed',
      'Lapsed',
    }.contains(_status)) {
      return BillStage.ended;
    }
    final passed =
        (passedLokSabha == null ? 0 : 1) + (passedRajyaSabha == null ? 0 : 1);
    if (passed == 2) return BillStage.passedBoth;
    if (passed == 1) return BillStage.passedOne;
    if (toCommittee != null && committeeReport == null) {
      return BillStage.committee;
    }
    return BillStage.introduced;
  }

  /// The stage in words exact enough to stand on their own.
  String get stageLabel => switch (stage) {
    BillStage.passedOne =>
      passedLokSabha != null ? 'Passed by Lok Sabha' : 'Passed by Rajya Sabha',
    BillStage.ended => switch (_status) {
      'Withdrawn' => 'Withdrawn',
      'Negatived' => 'Voted down',
      'Lapsed' => 'Lapsed',
      _ => 'Removed from the list',
    },
    final s => s.label,
  };

  /// The most recent thing that happened to it.
  DateTime? get lastMoved => [
    introduced, passedLokSabha, passedRajyaSabha, toCommittee, //
    committeeReport, assented,
  ].nonNulls.fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

  List<BillStep> get steps {
    BillStep step(String label, DateTime? date, {bool? done}) => (
      label: label,
      // The register has a few Bills passed years before they began.
      date: date != null && introduced != null && date.isBefore(introduced!)
          ? null
          : date,
      done: done ?? date != null,
    );
    final ls = step('Passed by Lok Sabha', passedLokSabha);
    final rs = step('Passed by Rajya Sabha', passedRajyaSabha);
    final all = [
      step('Introduced in $house', introduced, done: true),
      if (toCommittee != null) step('Sent to a committee', toCommittee),
      if (committeeReport != null) step('Committee reported', committeeReport),
      ...startedInRajyaSabha ? [rs, ls] : [ls, rs],
      step('Signed by the President', assented, done: stage == BillStage.law),
    ];
    if (stage != BillStage.ended) return all;
    return [
      ...all.where((s) => s.done),
      (label: stageLabel, date: null, done: true),
    ];
  }

  /// The four things every Bill has to get through, in order.
  List<BillStep> get hurdles {
    final law = stage == BillStage.law;
    String name(String label) => label
        .replaceFirst('Passed by ', '')
        .replaceFirst('Signed by the President', 'President signs')
        .replaceFirst('Introduced in $house', 'Introduced');
    return [
      for (final s in steps)
        if (s.label.startsWith('Introduced') ||
            s.label.startsWith('Passed by') ||
            s.label.startsWith('Signed'))
          (label: name(s.label), date: s.date, done: s.done || law),
    ];
  }

  /// What has to happen now, for someone who does not know the procedure.
  String get next => switch (stage) {
    BillStage.introduced =>
      'It has been introduced. Both Houses must pass it, and then the '
          'President signs it into law.',
    BillStage.committee =>
      'A committee of MPs is studying it and will report back. Then both '
          'Houses must pass it.',
    BillStage.passedOne =>
      'It now goes to the ${passedLokSabha != null ? 'Rajya' : 'Lok'} Sabha. '
          'If that House passes it too, it goes to the President.',
    BillStage.passedBoth =>
      'Both Houses have passed it. It becomes law when the President signs.',
    BillStage.law =>
      'It is now law. Some laws start at once; others start on a date the '
          'government announces.',
    BillStage.ended => 'It goes no further. A new Bill would be needed.',
  };

  /// Which text a summary describes; must match `billStage` in the backend.
  String get textStage => passedPdf != null ? 'passed' : 'introduced';

  /// The register lists some Bills twice. Keeps the fuller row, in order.
  static List<Bill> distinct(Iterable<Bill> bills) {
    final byKey = <String, Bill>{};
    for (final b in bills) {
      final seen = byKey[b.key];
      if (seen == null || b._filled > seen._filled) byKey[b.key] = b;
    }
    return byKey.values.toList();
  }
}

/// '2026-12-01 00:00:00.0' and '12/12/2026' (day first) both occur.
DateTime? parseDate(String? raw) {
  if (raw == null) return null;
  final slashed = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})').firstMatch(raw);
  if (slashed != null) {
    return DateTime(
      int.parse(slashed[3]!),
      int.parse(slashed[2]!),
      int.parse(slashed[1]!),
    );
  }
  return DateTime.tryParse(raw.split(' ').first);
}

const _small = {
  'and', 'of', 'the', 'in', 'for', 'to', 'on', 'or', 'by', 'from', 'with', //
};

/// The register shouts some titles and not others.
String tidyTitle(String raw) {
  final s = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (s != s.toUpperCase()) return s;
  var first = true;
  return s.toLowerCase().replaceAllMapped(RegExp(r"[a-z][a-z']*"), (m) {
    final word = m[0]!;
    final keep = !first && _small.contains(word);
    first = false;
    return keep ? word : word[0].toUpperCase() + word.substring(1);
  });
}

/// Only Parliament's own files are ever opened.
Uri? _pdf(String? raw) {
  if (raw == null) return null;
  final uri = Uri.tryParse(Uri.encodeFull(Uri.decodeFull(raw)));
  return uri != null && uri.scheme == 'https' && uri.host == 'sansad.in'
      ? uri
      : null;
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';
