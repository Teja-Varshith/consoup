import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Where the text in this app comes from, and what this app is not.
///
/// **Why this exists.** Google Play rejected the first submission under its
/// Misleading Claims policy, for two things an app carrying government
/// information must have regardless of whether it is affiliated:
///
/// * a clear, accessible link to the original government source, and
/// * a clear statement that the app does not represent a government entity.
///
/// Both are defined once, here. In the app they live in the side menu and on
/// the About & sources screen rather than on every reading screen, so the text
/// is not crowded by them; the same wording also goes into the Play listing
/// description, which Google checks as well as the app.
class OfficialSource {
  OfficialSource._();

  /// The statement of non-official status.
  static const disclaimer =
      'ConSoup is an independent app. It is not affiliated with, endorsed by, '
      'or representing the Government of India or any government entity.';

  static const disclaimerShort = 'Not a government app';

  /// The edition every article, schedule and amendment in the app was built
  /// from. Stated precisely, because "the Constitution" on its own does not say
  /// which version, and the text changes every time it is amended.
  static const edition = 'The Constitution of India (as on 1st May, 2024)';

  /// Law made since that edition, already worked into the text.
  static const updatedBy =
      'the Constitution (One Hundred and Seventh Amendment) Act, 2026';

  static final updateGazette = Uri.parse(
    'https://egazette.gov.in/WriteReadData/2026/278682.pdf',
  );

  /// The register the Bills section reads.
  static final billRegister = Uri.parse(
    'https://sansad.in/ls/legislation/bills',
  );

  static const publisher =
      'Legislative Department, Ministry of Law and Justice, Government of India';

  /// The document itself: the consolidated text as published by the
  /// Legislative Department, on the government's own hosting. This is the
  /// exact file `scripts/fetch.py` downloads and the whole corpus is generated
  /// from — the most direct source link the app can give.
  static final documentPdf = Uri.parse(
    'https://cdnbbsr.s3waas.gov.in/s380537a945c7aaa788ccfcdf1b99b5d8f'
    '/uploads/2024/07/20240716890312078.pdf',
  );

  /// The publisher's page for the text, where newer editions will appear.
  static final legislativePage = Uri.parse(
    'https://www.legislative.gov.in/constitution-of-india',
  );

  /// The Government of India's official repository of central laws, for anyone
  /// checking an amendment Act or a law the text refers to.
  static final indiaCode = Uri.parse('https://www.indiacode.nic.in/');

  /// The national portal's page on the Constitution.
  static final nationalPortal = Uri.parse(
    'https://www.india.gov.in/my-government/constitution-of-india',
  );

  /// Opens a source in the browser rather than inside the app, so the reader
  /// is visibly on the government site and not on a page ConSoup could have
  /// dressed up.
  static Future<void> open(BuildContext context, Uri uri) async {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not open ${uri.host}')));
    }
  }
}
