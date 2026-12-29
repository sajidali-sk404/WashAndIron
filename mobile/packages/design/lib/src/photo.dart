import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';
import 'widgets.dart';

/// A private pickup or issue photo through a short-lived link.
/// Tapping it opens the photo full screen.
class EvidencePhoto extends ConsumerWidget {
  const EvidencePhoto({
    required this.path,
    required this.name,
    this.issue = false,
    this.size = 84,
    super.key,
  });
  final String path;
  final String name;
  final bool issue;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (path: path, issue: issue);
    final link = ref.watch(photoLinkProvider(key));
    void retry() => ref.invalidate(photoLinkProvider(key));
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox.square(
        dimension: size,
        child: ColoredBox(
          color: Brand.soft,
          child: switch (link) {
            AsyncData(:final value) => Semantics(
              button: true,
              label: context.tr.openPhoto(name),
              child: InkWell(
                onTap: () => _open(context, value),
                child: Image.network(
                  '$value',
                  fit: BoxFit.cover,
                  cacheWidth: (size * 3).round(),
                  errorBuilder: (_, _, _) => _failed(context, retry),
                ),
              ),
            ),
            AsyncError() => _failed(context, retry),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }

  Widget _failed(BuildContext context, VoidCallback retry) => IconButton(
    tooltip: '${context.tr.photoUnavailable}. ${context.tr.retry}',
    onPressed: retry,
    icon: const Icon(Icons.refresh_rounded, color: Brand.blue),
  );

  void _open(BuildContext context, Uri link) => unawaited(
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Brand.navy,
        child: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  maxScale: 6,
                  child: Image.network(
                    '$link',
                    errorBuilder: (context, _, _) => Center(
                      child: Text(
                        context.tr.photoUnavailable,
                        style: context.text.bodyLarge?.copyWith(
                          color: Brand.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                top: 8,
                start: 8,
                child: IconButton.filled(
                  tooltip: context.tr.close,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
