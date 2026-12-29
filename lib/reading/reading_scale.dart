import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// How large the reader likes the text, kept between launches.
class ReadingScale extends Notifier<double> {
  static const sizes = [0.9, 1.0, 1.15, 1.3, 1.5];

  Future<File> get _file async =>
      File('${(await getApplicationSupportDirectory()).path}/reading_scale');

  @override
  double build() {
    unawaited(_restore());
    return 1;
  }

  Future<void> _restore() async {
    try {
      final saved = double.tryParse(await (await _file).readAsString());
      if (saved != null && sizes.contains(saved)) state = saved;
    } catch (_) {
      // Never changed on this phone.
    }
  }

  Future<void> set(double value) async {
    state = value;
    try {
      await (await _file).writeAsString('$value');
    } catch (error) {
      debugPrint('Text size not saved: $error');
    }
  }
}

final readingScaleProvider = NotifierProvider<ReadingScale, double>(
  ReadingScale.new,
);

/// Opens the text size control.
class TextSizeButton extends StatelessWidget {
  const TextSizeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.format_size_rounded),
      tooltip: 'Text size',
      onPressed: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => const _SizeSheet(),
      ),
    );
  }
}

class _SizeSheet extends ConsumerWidget {
  const _SizeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scale = ref.watch(readingScaleProvider);
    const sizes = ReadingScale.sizes;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Text size', style: Theme.of(context).textTheme.titleLarge),
            Slider(
              value: sizes.indexOf(scale).toDouble(),
              max: sizes.length - 1,
              divisions: sizes.length - 1,
              label: '${(scale * 100).round()}%',
              onChanged: (v) =>
                  ref.read(readingScaleProvider.notifier).set(sizes[v.round()]),
            ),
          ],
        ),
      ),
    );
  }
}

/// Applies the chosen size to the reading text beneath it, on top of whatever
/// the phone itself is set to.
class Scaled extends ConsumerWidget {
  final Widget child;
  const Scaled({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scale = ref.watch(readingScaleProvider);
    final system = MediaQuery.textScalerOf(context).scale(16) / 16;
    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(system * scale)),
      child: child,
    );
  }
}
