import 'package:flutter/foundation.dart';

/// One Part of the Constitution, and the articles it holds.
///
/// The Constitution divides its 395 articles into Parts, and this is that
/// division written down — the index the Articles section is built from. It is a
/// plain const list rather than an enum because four of the Parts are lettered
/// (IVA, IXA, IXB, XIVA), which makes for poor identifiers, and because nothing
/// switches exhaustively over Parts the way it does over sections.
///
/// Kept as data, not as a call to Firestore: the division into Parts is fixed by
/// the Constitution itself. Only the *text* of the articles is worth fetching,
/// and that lives in `lib/constitution.json`, keyed by article number.
@immutable
class ConstitutionPart {
  /// As the Constitution writes it: 'IV', 'IVA', 'XXII'. Also the path segment
  /// the detail route is addressed by, so it has to stay unique.
  final String numeral;

  final String name;

  /// The span of articles, exactly as they are numbered — which is not always a
  /// run of integers. Part IX ends at 243O, Part XII at 300A.
  final String range;

  /// Emptied out but still numbered. Part VII was repealed by the 7th Amendment
  /// in 1956 and the Parts after it were never renumbered, so it stays in the
  /// list with nothing to open.
  final bool repealed;

  const ConstitutionPart({
    required this.numeral,
    required this.name,
    required this.range,
    this.repealed = false,
  });

  /// 'Articles 12–35', or 'Article 368' for the Parts that hold exactly one.
  String get articleLabel =>
      range.contains('–') ? 'Articles $range' : 'Article $range';

  /// The article this Part opens with — '12', '51A', '243ZH'.
  ///
  /// The one end of [range] that can be relied on. The other end moves: 242 was
  /// repealed out of Part VIII and 342A added to Part XVI, so a Part's last
  /// article need not exist in any given copy of the text. Its first always
  /// does, which is why `ArticleRepository` slices from these alone.
  String get firstArticle => range.split('–').first;

  static ConstitutionPart? byNumeral(String numeral) {
    for (final part in all) {
      if (part.numeral == numeral) return part;
    }
    return null;
  }

  /// Every Part, in the order the Constitution sets them out.
  static const all = <ConstitutionPart>[
    ConstitutionPart(
      numeral: 'I',
      name: 'The Union and its Territory',
      range: '1–4',
    ),
    ConstitutionPart(numeral: 'II', name: 'Citizenship', range: '5–11'),
    ConstitutionPart(
      numeral: 'III',
      name: 'Fundamental Rights',
      range: '12–35',
    ),
    ConstitutionPart(
      numeral: 'IV',
      name: 'Directive Principles of State Policy',
      range: '36–51',
    ),
    ConstitutionPart(numeral: 'IVA', name: 'Fundamental Duties', range: '51A'),
    ConstitutionPart(numeral: 'V', name: 'The Union', range: '52–151'),
    ConstitutionPart(numeral: 'VI', name: 'The States', range: '152–237'),
    ConstitutionPart(
      numeral: 'VII',
      name: 'The States in Part B of the First Schedule',
      range: '238',
      repealed: true,
    ),
    ConstitutionPart(
      numeral: 'VIII',
      name: 'The Union Territories',
      range: '239–242',
    ),
    ConstitutionPart(numeral: 'IX', name: 'The Panchayats', range: '243–243O'),
    ConstitutionPart(
      numeral: 'IXA',
      name: 'The Municipalities',
      range: '243P–243ZG',
    ),
    ConstitutionPart(
      numeral: 'IXB',
      name: 'The Co-operative Societies',
      range: '243ZH–243ZT',
    ),
    ConstitutionPart(
      numeral: 'X',
      name: 'The Scheduled and Tribal Areas',
      range: '244–244A',
    ),
    ConstitutionPart(
      numeral: 'XI',
      name: 'Relations between the Union and the States',
      range: '245–263',
    ),
    ConstitutionPart(
      numeral: 'XII',
      name: 'Finance, Property, Contracts and Suits',
      range: '264–300A',
    ),
    ConstitutionPart(
      numeral: 'XIII',
      name: 'Trade, Commerce and Intercourse within India',
      range: '301–307',
    ),
    ConstitutionPart(
      numeral: 'XIV',
      name: 'Services under the Union and the States',
      range: '308–323',
    ),
    ConstitutionPart(numeral: 'XIVA', name: 'Tribunals', range: '323A–323B'),
    ConstitutionPart(numeral: 'XV', name: 'Elections', range: '324–329'),
    ConstitutionPart(
      numeral: 'XVI',
      name: 'Special Provisions relating to Certain Classes',
      range: '330–342A',
    ),
    ConstitutionPart(
      numeral: 'XVII',
      name: 'Official Language',
      range: '343–351',
    ),
    ConstitutionPart(
      numeral: 'XVIII',
      name: 'Emergency Provisions',
      range: '352–360',
    ),
    ConstitutionPart(numeral: 'XIX', name: 'Miscellaneous', range: '361–367'),
    ConstitutionPart(
      numeral: 'XX',
      name: 'Amendment of the Constitution',
      range: '368',
    ),
    ConstitutionPart(
      numeral: 'XXI',
      name: 'Temporary, Transitional and Special Provisions',
      range: '369–392',
    ),
    ConstitutionPart(
      numeral: 'XXII',
      name: 'Short Title, Commencement and Repeals',
      range: '393–395',
    ),
  ];
}
