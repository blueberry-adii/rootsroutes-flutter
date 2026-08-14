enum SavedTargetKind { destination, experience, accommodation }

class SavedPlace {
  final String id; // server-issued row id
  final SavedTargetKind kind;
  final String targetId;
  final String? targetName;
  final String? imageUrl;
  final DateTime createdAt;

  const SavedPlace({
    required this.id,
    required this.kind,
    required this.targetId,
    this.targetName,
    this.imageUrl,
    required this.createdAt,
  });
}
