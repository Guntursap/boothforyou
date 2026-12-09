import 'project_look.dart';

/// Saved booth project. Persists id/name/template plus the per-slot photo
/// file names kept in the project's own folder (see [ProjectPhotos]).
/// photoCount/updatedAt feed the home tile subtitle ("N · Diedit hari ini").

class Project {
  final String id;
  final String name;
  final String templateId;
  final String skinId;
  final String filterId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int photoCount;

  /// Per-slot file names inside the project folder; `''` = empty slot.
  final List<String> photoNames;

  /// Per-slot framing as `SlotCrop.key` (`scale|dx|dy`).
  final List<String> crops;

  /// Grading/caption hasil edit; lihat [ProjectLook].
  final ProjectLook look;

  const Project({
    required this.id,
    required this.name,
    required this.templateId,
    this.skinId = 'plain',
    this.filterId = 'none',
    required this.createdAt,
    DateTime? updatedAt,
    this.photoCount = 0,
    this.photoNames = const [],
    this.crops = const [],
    this.look = ProjectLook.empty,
  }) : updatedAt = updatedAt ?? createdAt;
  factory Project.create({
    required String name,
    required String templateId,
    required int existingCount,
    String skinId = 'plain',
  }) =>
      Project(
        id: 'p${DateTime.now().microsecondsSinceEpoch}_$existingCount',
        name: name,
        templateId: templateId,
        skinId: skinId,
        createdAt: DateTime.now(),
      );

  /// An identical copy with a fresh id, like the original Duplikat.
  Project duplicated(int existingCount) => Project(
        id: 'p${DateTime.now().microsecondsSinceEpoch}_$existingCount',
        name: name,
        templateId: templateId,
        skinId: skinId,
        filterId: filterId,
        createdAt: createdAt,
        photoCount: photoCount,
        photoNames: photoNames,
        crops: crops,
        look: look,
      );
  factory Project.fromJson(Map<String, dynamic> j) {
    final created =
        DateTime.tryParse(j['createdAt'] as String? ?? '') ??
            DateTime.now();
    return Project(
      id: j['id'] as String,
      name: j['name'] as String? ?? 'Tanpa judul',
      templateId: j['templateId'] as String? ?? '',
      skinId: j['skinId'] as String? ?? 'plain',
      filterId: j['filterId'] as String? ?? 'none',
      createdAt: created,
      updatedAt:
          DateTime.tryParse(j['updatedAt'] as String? ?? '') ??
              created,
      photoCount: (j['photoCount'] as num?)?.toInt() ?? 0,
      photoNames: [
        for (final n in (j['photos'] as List?) ?? const []) '$n',
      ],
      crops: [
        for (final c in (j['crops'] as List?) ?? const []) '$c',
      ],
      look: ProjectLook.fromJson(j['look']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'templateId': templateId,
        'skinId': skinId,
        'filterId': filterId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'photoCount': photoCount,
        'photos': photoNames,
        'crops': crops,
        'look': look.toJson(),
      };
  Project renamed(String name) => Project(
        id: id,
        name: name,
        templateId: templateId,
        skinId: skinId,
        filterId: filterId,
        createdAt: createdAt,
        updatedAt: updatedAt,
        photoCount: photoCount,
        photoNames: photoNames,
        crops: crops,
        look: look,
      );

  Project touched(
          {int? photoCount,
          List<String>? photoNames,
          List<String>? crops,
          ProjectLook? look}) =>
      Project(
        id: id,
        name: name,
        templateId: templateId,
        skinId: skinId,
        filterId: filterId,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        photoCount: photoCount ?? this.photoCount,
        photoNames: photoNames ?? this.photoNames,
        crops: crops ?? this.crops,
        look: look ?? this.look,
      );

  Project copyWithSkin(String skinId) =>
      touched()._with(skinId: skinId);

  Project copyWithTemplate(String templateId) =>
      touched()._with(templateId: templateId);

  Project _with({String? skinId, String? templateId}) => Project(
        id: id,
        name: name,
        templateId: templateId ?? this.templateId,
        skinId: skinId ?? this.skinId,
        filterId: filterId,
        createdAt: createdAt,
        updatedAt: updatedAt,
        photoCount: photoCount,
        photoNames: photoNames,
        crops: crops,
        look: look,
      );
}
