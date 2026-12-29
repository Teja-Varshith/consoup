import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/official_source.dart';

/// What ConSoup is, what it is not, and where every word in it comes from.
///
/// Reachable from the side menu, which also carries the one-line disclaimer.
/// This is where the whole account lives — which edition, who publishes it,
/// links to the official document on its government domain, what was done to
/// the text on the way into the app, and which parts are not the enacted text.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    return Scaffold(
      appBar: AppBar(title: const Text('About & sources')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 48),
        children: [
          // First, and set apart, because it is the thing that most needs
          // to be impossible to miss.
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.saffron.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.saffron.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Iconsax.info_circle, color: AppColors.saffron),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Not a government app',
                        style: reading.articleLead.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        OfficialSource.disclaimer,
                        style: reading.articleBody,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),
          Text('Where the text comes from', style: reading.articleTitle),
          const SizedBox(height: 12),
          Text(
            'Every article, schedule and amendment in this app is taken from '
            '${OfficialSource.edition}, published by the '
            '${OfficialSource.publisher}. It is updated with '
            '${OfficialSource.updatedBy}, in force from 12 December 2026.',
            style: reading.articleBody,
          ),
          const SizedBox(height: 16),

          _SourceLink(
            title: 'The Constitution of India (PDF)',
            subtitle: "The official document this app's text is taken from",
            uri: OfficialSource.documentPdf,
          ),
          _SourceLink(
            title: '107th Amendment Act (PDF)',
            subtitle: 'The Act as published in the Gazette of India',
            uri: OfficialSource.updateGazette,
          ),
          _SourceLink(
            title: 'Bills in Parliament',
            subtitle: 'The register behind the Bills section',
            uri: OfficialSource.billRegister,
          ),
          _SourceLink(
            title: 'Legislative Department',
            subtitle:
                'Ministry of Law and Justice — Constitution of India page',
            uri: OfficialSource.legislativePage,
          ),
          _SourceLink(
            title: 'India Code',
            subtitle:
                'Official repository of central Acts, including amendments',
            uri: OfficialSource.indiaCode,
          ),
          _SourceLink(
            title: 'National Portal of India',
            subtitle: 'Government of India',
            uri: OfficialSource.nationalPortal,
          ),

          const SizedBox(height: 28),
          Text('What has been done to it', style: reading.articleTitle),
          const SizedBox(height: 12),
          Text(
            'The text is reproduced as published, with the printed footnote '
            'markers removed so it reads as it stands today. The list of '
            'amendments and the articles each one changed is drawn from those '
            'footnotes.',
            style: reading.articleBody,
          ),
          const SizedBox(height: 12),
          Text(
            'The short titles and one-line descriptions of amendments are '
            'written by ConSoup. Anything marked as a summary or explanation '
            'is written by AI from the official text. It can be wrong, it is '
            'not the enacted text, and it should not be relied on as such.',
            style: reading.articleBody,
          ),

          const SizedBox(height: 28),
          Text('Checking something that matters', style: reading.articleTitle),
          const SizedBox(height: 12),
          Text(
            'For anything with legal consequences, read the official text at '
            'the source above, and take advice from a qualified lawyer. This '
            'app is a way to read and learn the Constitution, not a substitute '
            'for either.',
            style: reading.articleBody,
          ),
        ],
      ),
    );
  }
}

class _SourceLink extends StatelessWidget {
  final String title;
  final String subtitle;
  final Uri uri;

  const _SourceLink({
    required this.title,
    required this.subtitle,
    required this.uri,
  });

  @override
  Widget build(BuildContext context) {
    final reading = Theme.of(context).reading;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.rule),
      ),
      child: ListTile(
        onTap: () => OfficialSource.open(context, uri),
        title: Text(title, style: reading.articleLead.copyWith(fontSize: 16)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(subtitle, style: reading.meta),
            const SizedBox(height: 4),
            // The full address, visible, so the reader can see it is a
            // government domain before they tap — the whole point of the link.
            Text(
              uri.toString(),
              style: reading.meta.copyWith(
                color: AppColors.chakra,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.chakra,
              ),
            ),
          ],
        ),
        trailing: const Icon(Iconsax.export_3, size: 18),
      ),
    );
  }
}
