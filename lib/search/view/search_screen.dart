import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/home/view/app_bottom_nav.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/search/search.dart';
import 'package:indian_constitution/shared/app_colors.dart';
import 'package:indian_constitution/shared/app_theme.dart';
import 'package:indian_constitution/shared/section_tile.dart';

/// Search over every article, amendment and schedule. Works offline.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _field = TextEditingController();
  LibraryKind? _kind;

  static const _starters = [
    ('Right to education', '21A'),
    ('Freedom of speech', '19'),
    ('Arrest', '22'),
    ('President’s rule', '356'),
    ('GST', '279A'),
    ('Women’s reservation', '334A'),
  ];

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = _field.text;
    final all = search(
      ref.watch(searchIndexProvider),
      query.replaceAll('’', "'"),
    );
    final hits = _kind == null
        ? all
        : all.where((h) => h.doc.ref.kind == _kind).toList();

    return Scaffold(
      backgroundColor: AppColors.paper,
      bottomNavigationBar: const AppBottomNav(current: AppDestination.search),
      appBar: AppBar(
        toolbarHeight: 76,
        titleSpacing: 0,
        title: Padding(
          padding: EdgeInsets.only(
            left: Navigator.canPop(context) ? 0 : 20,
            right: 20,
          ),
          child: TextField(
            controller: _field,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
            style: theme.textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: 'Article number, word or topic',
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Clear',
                      onPressed: () => setState(_field.clear),
                    ),
            ),
          ),
        ),
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        children: [
          if (query.trim().isEmpty) ...[
            const ListHeading('Often looked up'),
            for (final (label, number) in _starters)
              SectionTile(
                badge: number,
                title: label,
                accent: AppColors.seal,
                onTap: () => context.push('/article/$number'),
              ),
          ] else if (all.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Text(
                'Nothing matches “${query.trim()}”. Try one word, or an '
                'article number such as 21A.',
                style: theme.reading.articleBody,
              ),
            )
          else ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                for (final kind in <LibraryKind?>[null, ...LibraryKind.values])
                  if (kind == null || all.any((h) => h.doc.ref.kind == kind))
                    ChoiceChip(
                      label: Text(kind?.plural ?? 'All'),
                      selected: _kind == kind,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _kind = kind),
                    ),
              ],
            ),
            for (final hit in hits)
              SectionTile(
                badge: hit.doc.number == '0' ? 'P' : hit.doc.number,
                title: hit.doc.title,
                subtitle: [
                  if (hit.doc.ref.kind != LibraryKind.article)
                    hit.doc.ref.kind.label,
                  ?hit.excerpt,
                ].join(' · '),
                accent: accentOf(hit.doc.ref.kind),
                onTap: () => context.push(hit.doc.path),
              ),
          ],
        ],
      ),
    );
  }
}
