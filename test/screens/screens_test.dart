import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:indian_constitution/ai/explanation.dart';
import 'package:indian_constitution/amendments/view/amendment_screen.dart';
import 'package:indian_constitution/articles/model/constitution_part.dart';
import 'package:indian_constitution/articles/view/article_screen.dart';
import 'package:indian_constitution/articles/view/part_articles_screen.dart';
import 'package:indian_constitution/bills/model/bill.dart';
import 'package:indian_constitution/bills/repository/bill_repository.dart';
import 'package:indian_constitution/bills/view/bill_screen.dart';
import 'package:indian_constitution/bills/view/bills_screen.dart';
import 'package:indian_constitution/home/model/constitution_section.dart';
import 'package:indian_constitution/home_screen.dart';
import 'package:indian_constitution/library/view/saved_screen.dart';
import 'package:indian_constitution/preamble/view/preamble_screen.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/schedules/view/schedule_screen.dart';
import 'package:indian_constitution/search/view/search_screen.dart';

import '../bills_test.dart' show row;
import '../support/harness.dart';

const _pdf = 'https://sansad.in/getFile/a.pdf';

final _rows = [
  row({
    'billName': 'THE NATIONAL HIGHWAYS (AMENDMENT) BILL, 2026',
    'billNumber': '183',
    'billIntroducedFile': _pdf,
    'ministryName': 'ROAD TRANSPORT AND HIGHWAYS',
    'billCategory': 'Financial Bill',
  }),
  row({'billNumber': '185'}),
  row({
    'billName':
        'THE CONSTITUTION (ONE HUNDRED AND THIRTY-SECOND AMENDMENT) BILL, 2026',
    'ministryName': 'LAW AND JUSTICE',
    'billCategory': 'Constitutional Amendment Bill',
    'billPassedInLSDate': '2026-12-01',
    'billPassedInRSDate': '2026-12-03',
    'billAssentedDate': '12/12/2026',
    'billIntroducedFile': _pdf,
    'billPassedInBothHousesFile': _pdf,
    'billNumber': '158',
    'status': 'Passed',
  }),
  row({
    'billName':
        'THE CONSTITUTION (ONE HUNDRED AND THIRTY-FIRST AMENDMENT) BILL, 2026',
    'billNumber': '107',
    'status': 'Negatived',
    'billIntroducedDate': '2026-04-16',
  }),
];

final _client = MockClient(
  (_) async => http.Response(
    jsonEncode({
      '_metadata': {'totalPages': 1},
      'records': _rows,
    }),
    200,
  ),
);

final _sample = Explanation.parse({
  'status': 'ready',
  'summary': 'SAMPLE TEXT for layout only. ' * 5,
  'points': [
    'Sample point one, long enough to wrap on to a second line.',
    'Sample point two.',
  ],
  'changes': ['Sample change one.', 'Sample change two.'],
  'example': 'Suppose this is a sample example.',
})!;

void main() {
  setUpAll(loadFonts);

  final net = [
    billRepositoryProvider.overrideWithValue(
      BillRepository(
        _client,
        directory: () async => throw StateError('no disk in this test'),
      ),
    ),
  ];
  final connected = [
    ...net,
    explanationRepositoryProvider.overrideWithValue(
      ExplanationRepository(_client, base: 'https://example.test'),
    ),
    explanationProvider.overrideWith((ref, key) async => _sample),
  ];

  for (final (name, screen) in <(String, Widget)>[
    ('article', const ArticleScreen(number: '19')),
    ('article_long_title', const ArticleScreen(number: '371A')),
    ('article_repealed', const ArticleScreen(number: '238')),
    ('part', PartArticlesScreen(part: ConstitutionPart.byNumeral('III'))),
    ('amendment', const AmendmentScreen(number: 107)),
    ('amendment_bare', const AmendmentScreen(number: 71)),
    ('schedule', const ScheduleScreen(number: 7)),
    ('saved', const SavedScreen()),
    ('search', const SearchScreen()),
    ('bills', const BillsScreen()),
    ('bill', BillScreen(bill: Bill.fromJson(_rows[2]))),
  ]) {
    testWidgets('$name renders', (tester) async {
      await pumpScreen(tester, screen, overrides: connected);
      expect(tester.takeException(), isNull);
      await shot(tester, name);
    });
    testWidgets('$name survives a small phone with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpScreen(
        tester,
        screen,
        overrides: connected,
        width: 320,
        height: 600,
      );
      expect(tester.takeException(), isNull);
    });
  }

  // The sample Bill carries the number of the 107th Amendment, so it is one the
  // app can explain with no server.
  testWidgets('a Bill is explained with no server', (tester) async {
    await pumpScreen(
      tester,
      BillScreen(bill: Bill.fromJson({..._rows[2], 'billNumber': '158'})),
      overrides: net,
      height: 4200,
    );
    expect(find.text('Who it affects'), findsOneWidget);
    expect(find.text('What MPs said'), findsOneWidget);
    expect(find.text('In favour'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await shot(tester, 'bill_explained');
  });

  testWidgets('a Bill nobody explained says so', (tester) async {
    await pumpScreen(
      tester,
      BillScreen(bill: Bill.fromJson({..._rows[1], 'billNumber': '9999'})),
      overrides: net,
    );
    expect(find.textContaining('not explained this Bill yet'), findsOneWidget);
  });

  const preamble = Scaffold(
    body: SingleChildScrollView(child: PreambleScreen()),
  );

  testWidgets('preamble opens on the meaning, original a tap away', (
    tester,
  ) async {
    await pumpScreen(tester, preamble, overrides: net, height: 2300);
    expect(find.text('Who made it?'), findsOneWidget);
    await shot(tester, 'preamble');

    await tester.tap(find.text('Original text'));
    await settle(tester);
    expect(find.textContaining('SOCIALIST SECULAR'), findsOneWidget);
    await shot(tester, 'preamble_original');

    await tester.tap(find.text('Show the 1949 version'));
    await settle(tester);
    expect(find.textContaining('SOCIALIST SECULAR'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('preamble survives a small phone with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpScreen(tester, preamble, overrides: net, width: 320, height: 600);
    expect(tester.takeException(), isNull);
  });

  for (final section in ConstitutionSection.values) {
    testWidgets('home shows ${section.name}', (tester) async {
      await pumpScreen(
        tester,
        const HomeScreen(),
        overrides: [
          ...net,
          selectedSectionProvider.overrideWith(() => _At(section)),
        ],
      );
      expect(tester.takeException(), isNull);
      await shot(tester, 'home_${section.name}');
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Explained shows the summary, and hides with no server', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const ArticleScreen(number: '21A'),
      overrides: connected,
    );
    await tester.tap(find.text('Explained'));
    await settle(tester);
    expect(find.textContaining('SAMPLE TEXT'), findsOneWidget);
    await shot(tester, 'explained');

    await tester.pumpWidget(const SizedBox());
    await pumpScreen(
      tester,
      const ArticleScreen(number: '21A'),
      overrides: net,
    );
    expect(find.text('Explained'), findsNothing);
  });

  testWidgets('an article with struck-down words says so', (tester) async {
    await pumpScreen(tester, const ArticleScreen(number: '124'));
    expect(find.textContaining('are not in force'), findsOneWidget);
    await shot(tester, 'article_note');

    await tester.pumpWidget(const SizedBox());
    await pumpScreen(tester, const ArticleScreen(number: '21'));
    expect(find.textContaining('are not in force'), findsNothing);
  });

  testWidgets('typing finds an article', (tester) async {
    await pumpScreen(tester, const SearchScreen());
    await tester.enterText(find.byType(TextField), 'habeas corpus');
    await settle(tester);
    expect(find.text('32'), findsOneWidget);
    await shot(tester, 'search_results');
  });
}

class _At extends SelectedSection {
  final ConstitutionSection section;
  _At(this.section);
  @override
  ConstitutionSection build() => section;
}
