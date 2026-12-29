import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:indian_constitution/bills/model/bill.dart';
import 'package:indian_constitution/bills/repository/bill_repository.dart';

Map<String, dynamic> row([Map<String, dynamic> extra = const {}]) => {
  'billNumber': '158',
  'billYear': 2026,
  'billName': 'THE MOTOR VEHICLES (AMENDMENT) BILL, 2026',
  'billType': 'Government',
  'billIntroducedInHouse': 'Lok Sabha',
  'billIntroducedDate': '2026-11-30 00:00:00.0',
  'status': 'Pending',
  ...extra,
};

void main() {
  test('reads both date styles the register uses, day first', () {
    expect(parseDate('2026-12-01 00:00:00.0'), DateTime(2026, 12));
    expect(parseDate('03/12/2026'), DateTime(2026, 12, 3));
    expect(parseDate(null), isNull);
  });

  test('a signed Bill is law even while the register says Passed', () {
    final bill = Bill.fromJson(
      row({
        'billPassedInLSDate': '2026-12-01 00:00:00.0',
        'billPassedInRSDate': '2026-12-03 00:00:00.0',
        'billAssentedDate': '12/12/2026',
        'status': 'Passed',
      }),
    );
    expect(bill.stage, BillStage.law);
    expect(bill.lastMoved, DateTime(2026, 12, 12));
    expect(bill.steps.every((s) => s.done), isTrue);
  });

  test('names the House that passed it, and Bills that ended', () {
    expect(
      Bill.fromJson(row({'billPassedInRSDate': '2026-12-03'})).stageLabel,
      'Passed by Rajya Sabha',
    );
    expect(
      Bill.fromJson(row({'status': 'Negatived'})).stageLabel,
      'Voted down',
    );
  });

  test('keys match the backend, and titles are not shouted', () {
    final bill = Bill.fromJson(row());
    expect(bill.key, 'ls-g-2026-158');
    expect(bill.title, 'The Motor Vehicles (Amendment) Bill, 2026');
  });

  test('keeps the fuller of two copies and only links to Parliament', () {
    final fuller = row({
      'billAssentedDate': '12/12/2026',
      'billIntroducedFile': 'https://evil.example/a.pdf',
    });
    final bills = Bill.distinct([row(), fuller].map(Bill.fromJson));
    expect(bills.single.stage, BillStage.law);
    expect(bills.single.introducedPdf, isNull);
  });

  test('shows the saved list when offline, but not for a search', () async {
    final dir = Directory.systemTemp.createTempSync('bills');
    addTearDown(() => dir.deleteSync(recursive: true));
    var online = true;
    final repo = BillRepository(
      MockClient((request) async {
        if (!online) throw const SocketException('offline');
        return http.Response(
          jsonEncode({
            '_metadata': {'totalPages': 3},
            'records': [row()],
          }),
          200,
        );
      }),
      directory: () async => dir,
    );
    expect((await repo.load(const BillQuery())).more, isTrue);
    online = false;
    final saved = await repo.load(const BillQuery());
    expect(saved.bills, hasLength(1));
    expect(saved.savedAt, isNotNull);
    expect(
      () => repo.load(const BillQuery(text: 'x')),
      throwsA(isA<SocketException>()),
    );
  });
}
