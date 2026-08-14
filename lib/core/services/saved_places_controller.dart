import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/saved_place.dart';
import 'providers.dart';

/// Session-scoped cache of the user's saved places. Backed by
/// [SavedPlacesRepository]; both writes and initial hydration go through it.
class SavedPlacesController extends StateNotifier<List<SavedPlace>> {
  final Ref _ref;
  SavedPlacesController(this._ref) : super(const []);

  Future<void> hydrate() async {
    final list = await _ref.read(savedPlacesRepoProvider).list();
    state = list;
  }

  /// Returns true when the given target is bookmarked in this session.
  bool isSaved(SavedTargetKind kind, String targetId) =>
      state.any((s) => s.kind == kind && s.targetId == targetId);

  /// Server-issued row id for a bookmark (needed for delete).
  String? savedIdFor(SavedTargetKind kind, String targetId) =>
      state
          .cast<SavedPlace?>()
          .firstWhere(
            (s) => s!.kind == kind && s.targetId == targetId,
            orElse: () => null,
          )
          ?.id;

  /// Optimistic bookmark. Rolls back on server failure.
  Future<bool> toggle({
    required SavedTargetKind kind,
    required String targetId,
    String? name,
    String? imageUrl,
  }) async {
    final repo = _ref.read(savedPlacesRepoProvider);
    final existingId = savedIdFor(kind, targetId);
    if (existingId != null) {
      // Optimistic remove.
      final before = state;
      state = state.where((s) => s.id != existingId).toList();
      final ok = await repo.remove(existingId);
      if (!ok) {
        state = before;
        return false;
      }
      return true;
    }

    // Optimistic add with placeholder id; replace with server id on success.
    final placeholder = SavedPlace(
      id: '__pending__$targetId',
      kind: kind,
      targetId: targetId,
      targetName: name,
      imageUrl: imageUrl,
      createdAt: DateTime.now(),
    );
    state = [placeholder, ...state];

    final serverId = await repo.save(
      destinationId:
          kind == SavedTargetKind.destination ? targetId : null,
      experienceId:
          kind == SavedTargetKind.experience ? targetId : null,
      accommodationId:
          kind == SavedTargetKind.accommodation ? targetId : null,
    );
    if (serverId == null) {
      // Roll back the placeholder.
      state = state.where((s) => s.id != placeholder.id).toList();
      return false;
    }
    state = state
        .map((s) => s.id == placeholder.id
            ? SavedPlace(
                id: serverId,
                kind: kind,
                targetId: targetId,
                targetName: name,
                imageUrl: imageUrl,
                createdAt: s.createdAt,
              )
            : s)
        .toList();
    return true;
  }
}

final savedPlacesProvider =
    StateNotifierProvider<SavedPlacesController, List<SavedPlace>>(
        (ref) => SavedPlacesController(ref));
