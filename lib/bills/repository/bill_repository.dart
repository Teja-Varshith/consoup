import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:indian_constitution/ai/explanation.dart';
import 'package:indian_constitution/bills/model/bill.dart';
import 'package:path_provider/path_provider.dart';

/// What the reader has asked the tracker to show.
@immutable
class BillQuery {
  final String text;
  final bool privateMembers;
  final bool lawsOnly;

  const BillQuery({
    this.text = '',
    this.privateMembers = false,
    this.lawsOnly = false,
  });

  BillQuery copyWith({String? text, bool? privateMembers, bool? lawsOnly}) =>
      BillQuery(
        text: text ?? this.text,
        privateMembers: privateMembers ?? this.privateMembers,
        lawsOnly: lawsOnly ?? this.lawsOnly,
      );

  bool get isDefault => text.isEmpty && !privateMembers && !lawsOnly;
}

typedef BillPage = ({List<Bill> bills, bool more, DateTime? savedAt});

/// Bills straight from the register on sansad.in, Parliament's own site.
///
/// No server of ours in between: the register is public and already current.
/// The first page is kept on disk so the tracker opens with no signal.
class BillRepository {
  final http.Client _client;
  final Future<Directory> Function() _directory;

  BillRepository(this._client, {Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;

  static const pageSize = 40;

  Future<File> get _cache async =>
      File('${(await _directory()).path}/bills.json');

  Future<BillPage> load(BillQuery query, {int page = 1}) async {
    if (kIsWeb) return _preview(query);
    final uri = Uri.https('sansad.in', '/api_rs/legislation/getBills', {
      'page': '$page',
      'size': '$pageSize',
      'locale': 'en',
      'sortOn': 'billIntroducedDate',
      'sortBy': 'desc',
      'billType': query.privateMembers ? 'Private Member' : 'Government',
      if (query.lawsOnly) 'billStatus': 'Assented',
      if (query.text.trim().isNotEmpty) 'billName': query.text.trim(),
    });
    final keep = query.isDefault && page == 1;
    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw HttpException('register answered ${response.statusCode}');
      }
      final body = utf8.decode(response.bodyBytes);
      final parsed = _parse(body, page);
      if (keep) {
        try {
          await (await _cache).writeAsString(body, flush: true);
        } catch (error) {
          debugPrint('Bill cache not written: $error');
        }
      }
      return parsed;
    } catch (_) {
      if (!keep) rethrow;
      final file = await _cache;
      if (!file.existsSync()) rethrow;
      final saved = _parse(await file.readAsString(), page);
      return (
        bills: saved.bills,
        more: false,
        savedAt: file.lastModifiedSync(),
      );
    }
  }

  /// The register refuses requests from browsers, so the web preview reads a
  /// copy saved in web/dev, which is never part of the phone app.
  Future<BillPage> _preview(BillQuery query) async {
    final kind = query.privateMembers ? 'private' : 'government';
    final response = await _client.get(
      Uri.base.resolve('/dev/bills_$kind.json'),
    );
    if (response.statusCode != 200) {
      throw http.ClientException('no saved bills');
    }
    final all = _parse(utf8.decode(response.bodyBytes), 1).bills;
    final text = query.text.trim().toLowerCase();
    return (
      bills: [
        for (final bill in all)
          if (bill.title.toLowerCase().contains(text) &&
              (!query.lawsOnly || bill.stage == BillStage.law))
            bill,
      ],
      more: false,
      savedAt: null,
    );
  }

  BillPage _parse(String body, int page) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final rows = (json['records'] as List).cast<Map<String, dynamic>>();
    final pages = (json['_metadata'] as Map)['totalPages'] as int? ?? 1;
    return (
      bills: Bill.distinct(rows.map(Bill.fromJson)),
      more: page < pages,
      savedAt: null,
    );
  }
}

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final billRepositoryProvider = Provider<BillRepository>(
  (ref) => BillRepository(ref.watch(httpClientProvider)),
);

/// Bills explained in the app itself, by [Bill.key].
final billNotesProvider = FutureProvider<Map<String, Explanation>>((ref) async {
  final raw = await rootBundle.loadString('assets/bills_explained.json');
  return {
    for (final MapEntry(:key, :value)
        in (jsonDecode(raw) as Map<String, dynamic>).entries)
      key: Explanation.bundled(value as Map<String, dynamic>),
  };
});

@immutable
class BillList {
  final BillQuery query;
  final List<Bill> bills;
  final bool more;
  final bool loadingMore;
  final DateTime? savedAt;

  const BillList({
    required this.query,
    required this.bills,
    required this.more,
    this.loadingMore = false,
    this.savedAt,
  });
}

/// The tracker's list: one query, growing a page at a time.
class BillsController extends AsyncNotifier<BillList> {
  var _query = const BillQuery();
  var _page = 1;

  BillQuery get query => _query;

  @override
  Future<BillList> build() => _first();

  Future<BillList> _first() async {
    final asked = _query;
    _page = 1;
    final got = await ref.read(billRepositoryProvider).load(asked);
    return BillList(
      query: asked,
      bills: got.bills,
      more: got.more,
      savedAt: got.savedAt,
    );
  }

  Future<void> show(BillQuery query) async {
    _query = query;
    state = const AsyncLoading();
    final next = await AsyncValue.guard(_first);
    // A slower answer to an earlier question must not replace this one.
    if (identical(_query, query)) state = next;
  }

  Future<void> refresh() async {
    final asked = _query;
    final next = await AsyncValue.guard(_first);
    if (identical(_query, asked)) state = next;
  }

  Future<void> more() async {
    final now = state.value;
    if (now == null || !now.more || now.loadingMore) return;
    final asked = _query;
    BillList with_({List<Bill>? bills, bool? more, bool loading = false}) =>
        BillList(
          query: now.query,
          bills: bills ?? now.bills,
          more: more ?? now.more,
          loadingMore: loading,
          savedAt: now.savedAt,
        );
    state = AsyncData(with_(loading: true));
    try {
      final got = await ref
          .read(billRepositoryProvider)
          .load(asked, page: _page + 1);
      if (!identical(_query, asked)) return;
      _page++;
      state = AsyncData(
        with_(
          bills: Bill.distinct([...now.bills, ...got.bills]),
          more: got.more,
        ),
      );
    } catch (_) {
      if (identical(_query, asked)) state = AsyncData(with_());
    }
  }
}

final billsProvider = AsyncNotifierProvider<BillsController, BillList>(
  BillsController.new,
);
