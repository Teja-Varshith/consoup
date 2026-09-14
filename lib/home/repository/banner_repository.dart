import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:indian_constitution/home/model/home_banner.dart';

/// Reads the home carousel's content from Firestore.
///
/// The collection is `home_banners`, one document per slide — see
/// [HomeBanner.toMap] for the field shape. Content is world-readable and
/// never client-writable; banners are authored in the console.
class BannerRepository {
  final FirebaseFirestore _firestore;

  BannerRepository({required FirebaseFirestore firestore})
    : _firestore = firestore;

  static const collectionPath = 'home_banners';

  /// Live banners, ordered.
  ///
  /// The whole collection is fetched and then filtered and sorted in Dart.
  /// A server-side `where(active) + orderBy(order)` would need a composite
  /// index, and would also hide any banner authored without an `active`
  /// field — too sharp an edge for a handful of documents.
  ///
  /// The stream never emits an error: a failed read (offline, or rules
  /// rejecting it) becomes an empty list, which the screen renders as the
  /// bundled defaults. A banner is not worth an error state on the home page.
  Stream<List<HomeBanner>> watchBanners() {
    return _firestore
        .collection(collectionPath)
        .snapshots()
        .map(_parseAll)
        .handleError((Object error) {
          debugPrint('Banner load failed: $error');
        });
  }

  List<HomeBanner> _parseAll(QuerySnapshot<Map<String, dynamic>> snapshot) {
    final banners = <HomeBanner>[];

    for (final doc in snapshot.docs) {
      // One malformed document must not empty the whole carousel, so parsing
      // is per-document and a failure only drops that slide.
      try {
        final banner = HomeBanner.fromMap(doc.id, doc.data());
        if (banner.isRenderable) banners.add(banner);
      } catch (error) {
        debugPrint('Skipped banner ${doc.id}: $error');
      }
    }

    banners.sort((a, b) => a.order.compareTo(b.order));
    return banners;
  }
}

final bannerRepositoryProvider = Provider<BannerRepository>((ref) {
  return BannerRepository(firestore: FirebaseFirestore.instance);
});
