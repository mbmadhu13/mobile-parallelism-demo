import 'package:collection/collection.dart';

enum StatusType {
  image,
  video,
}

class StatusItem {
  /// Unique identifier for the status.
  /// We use the originalPath when available, otherwise the savedPath.
  final String id;

  /// Absolute path of the original WhatsApp / WhatsApp Business status file.
  final String originalPath;

  /// Absolute path of the file once it's saved into the app's folder.
  /// Will be null when the status has not been saved yet.
  final String? savedPath;

  final StatusType type;
  final bool isFavorite;
  final bool isSaved;
  final DateTime modifiedAt;
  final bool fromBusiness;

  const StatusItem({
    required this.id,
    required this.originalPath,
    required this.savedPath,
    required this.type,
    required this.isFavorite,
    required this.isSaved,
    required this.modifiedAt,
    required this.fromBusiness,
  });

  String get displayPath => savedPath ?? originalPath;

  bool get isImage => type == StatusType.image;

  bool get isVideo => type == StatusType.video;

  StatusItem copyWith({
    String? id,
    String? originalPath,
    String? savedPath,
    StatusType? type,
    bool? isFavorite,
    bool? isSaved,
    DateTime? modifiedAt,
    bool? fromBusiness,
  }) {
    return StatusItem(
      id: id ?? this.id,
      originalPath: originalPath ?? this.originalPath,
      savedPath: savedPath ?? this.savedPath,
      type: type ?? this.type,
      isFavorite: isFavorite ?? this.isFavorite,
      isSaved: isSaved ?? this.isSaved,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      fromBusiness: fromBusiness ?? this.fromBusiness,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StatusItem &&
        other.id == id &&
        other.originalPath == originalPath &&
        other.savedPath == savedPath &&
        other.type == type &&
        other.isFavorite == isFavorite &&
        other.isSaved == isSaved &&
        other.fromBusiness == fromBusiness &&
        other.modifiedAt == modifiedAt;
  }

  @override
  int get hashCode => const ListEquality().hash([
        id,
        originalPath,
        savedPath,
        type,
        isFavorite,
        isSaved,
        modifiedAt,
        fromBusiness,
      ]);
}