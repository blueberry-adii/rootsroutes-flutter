import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/providers.dart';
import '../../core/services/saved_places_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/saved_place.dart';

/// Compact bookmark IconButton wired to the saved-places controller.
/// Shows a filled/hollow bookmark based on server state and disables itself
/// when the app is in mock/offline mode so we don't set expectations.
class SaveButton extends ConsumerWidget {
  final SavedTargetKind kind;
  final String targetId;
  final String? name;
  final String? imageUrl;
  final Color? filledColor;
  const SaveButton({
    super.key,
    required this.kind,
    required this.targetId,
    this.name,
    this.imageUrl,
    this.filledColor,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedPlacesProvider
        .select((s) => s.any((p) => p.kind == kind && p.targetId == targetId)));
    final live = ref.watch(apiLiveProvider);
    final rr = context.rr;
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: !live
          ? 'Sign in with the backend live to save.'
          : (saved ? 'Remove bookmark' : 'Save'),
      onPressed: !live
          ? null
          : () async {
              final ctrl = ref.read(savedPlacesProvider.notifier);
              final ok = await ctrl.toggle(
                kind: kind,
                targetId: targetId,
                name: name,
                imageUrl: imageUrl,
              );
              if (!context.mounted) return;
              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Couldn\'t save. Try again.')),
                );
              }
            },
      icon: Icon(
        saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
        color: !live
            ? rr.textMuted
            : (saved ? (filledColor ?? scheme.primary) : scheme.onSurface),
      ),
    );
  }
}
