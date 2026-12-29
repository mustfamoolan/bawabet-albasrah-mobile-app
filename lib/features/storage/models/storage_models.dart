/// Models for the Bawabet Al-Basrah Mobile Archive / Storage module.
class StorageNodeModel {
  final int id;
  final int? parentId;
  final String nodeType; // 'folder' | 'file'
  final String name;
  final String path;
  final String extension;
  final String mimeType;
  final String category;
  final int sizeBytes;
  final bool isStarred;
  final bool isSystem;
  final bool isRestricted;
  final String linkedEntityType;
  final int? linkedEntityId;
  final String description;
  final int childrenCount;
  final String downloadUrl;
  final bool isPreviewable;
  final String createdAt;
  final String updatedAt;

  const StorageNodeModel({
    required this.id,
    this.parentId,
    required this.nodeType,
    required this.name,
    required this.path,
    this.extension = '',
    this.mimeType = '',
    this.category = '',
    this.sizeBytes = 0,
    this.isStarred = false,
    this.isSystem = false,
    this.isRestricted = false,
    this.linkedEntityType = '',
    this.linkedEntityId,
    this.description = '',
    this.childrenCount = 0,
    this.downloadUrl = '',
    this.isPreviewable = false,
    this.createdAt = '',
    this.updatedAt = '',
  });

  bool get isFolder => nodeType == 'folder';
  bool get isPdf => extension.toLowerCase() == 'pdf' || category == 'pdf';
  bool get isDocx =>
      extension.toLowerCase() == 'docx' || extension.toLowerCase() == 'doc';
  bool get isImage => category == 'image';

  StorageNodeModel copyWith({
    String? name,
    bool? isStarred,
    int? childrenCount,
  }) {
    return StorageNodeModel(
      id: id,
      parentId: parentId,
      nodeType: nodeType,
      name: name ?? this.name,
      path: path,
      extension: extension,
      mimeType: mimeType,
      category: category,
      sizeBytes: sizeBytes,
      isStarred: isStarred ?? this.isStarred,
      isSystem: isSystem,
      isRestricted: isRestricted,
      linkedEntityType: linkedEntityType,
      linkedEntityId: linkedEntityId,
      description: description,
      childrenCount: childrenCount ?? this.childrenCount,
      downloadUrl: downloadUrl,
      isPreviewable: isPreviewable,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory StorageNodeModel.fromJson(Map<String, dynamic> j) {
    return StorageNodeModel(
      id: (j['id'] as num?)?.toInt() ?? 0,
      parentId: (j['parent_id'] as num?)?.toInt(),
      nodeType: (j['node_type'] ?? 'file').toString(),
      name: (j['name'] ?? '').toString(),
      path: (j['path'] ?? '').toString(),
      extension: (j['extension'] ?? '').toString(),
      mimeType: (j['mime_type'] ?? '').toString(),
      category: (j['category'] ?? '').toString(),
      sizeBytes: (j['size_bytes'] as num?)?.toInt() ?? 0,
      isStarred: j['is_starred'] == true,
      isSystem: j['is_system'] == true,
      isRestricted: j['is_restricted'] == true,
      linkedEntityType: (j['linked_entity_type'] ?? '').toString(),
      linkedEntityId: (j['linked_entity_id'] as num?)?.toInt(),
      description: (j['description'] ?? '').toString(),
      childrenCount: (j['children_count'] as num?)?.toInt() ?? 0,
      downloadUrl: (j['download_url'] ?? '').toString(),
      isPreviewable: j['is_previewable'] == true,
      createdAt: (j['created_at'] ?? '').toString(),
      updatedAt: (j['updated_at'] ?? '').toString(),
    );
  }
}

class StorageBreadcrumbModel {
  final int? id;
  final String name;
  final String path;

  const StorageBreadcrumbModel({
    this.id,
    required this.name,
    this.path = '',
  });

  factory StorageBreadcrumbModel.fromJson(Map<String, dynamic> j) {
    return StorageBreadcrumbModel(
      id: (j['id'] as num?)?.toInt(),
      name: (j['name'] ?? '').toString(),
      path: (j['path'] ?? '').toString(),
    );
  }
}

class StorageBrowseResult {
  final StorageNodeModel? currentFolder;
  final List<StorageBreadcrumbModel> breadcrumbs;
  final List<StorageNodeModel> items;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;
  final int foldersCount;
  final int filesCount;
  final int totalBytes;

  const StorageBrowseResult({
    this.currentFolder,
    this.breadcrumbs = const [],
    this.items = const [],
    this.total = 0,
    this.page = 1,
    this.pageSize = 30,
    this.totalPages = 1,
    this.foldersCount = 0,
    this.filesCount = 0,
    this.totalBytes = 0,
  });

  factory StorageBrowseResult.fromJson(Map<String, dynamic> j) {
    final rawFolder = j['current_folder'];
    final rawCrumbs = (j['breadcrumbs'] as List?) ?? const [];
    final rawItems = (j['items'] as List?) ?? const [];
    return StorageBrowseResult(
      currentFolder: rawFolder is Map<String, dynamic>
          ? StorageNodeModel.fromJson(rawFolder)
          : null,
      breadcrumbs: rawCrumbs
          .whereType<Map<String, dynamic>>()
          .map(StorageBreadcrumbModel.fromJson)
          .toList(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(StorageNodeModel.fromJson)
          .toList(),
      total: (j['total'] as num?)?.toInt() ?? 0,
      page: (j['page'] as num?)?.toInt() ?? 1,
      pageSize: (j['page_size'] as num?)?.toInt() ?? 30,
      totalPages: (j['total_pages'] as num?)?.toInt() ?? 1,
      foldersCount: (j['folders_count'] as num?)?.toInt() ?? 0,
      filesCount: (j['files_count'] as num?)?.toInt() ?? 0,
      totalBytes: (j['total_bytes'] as num?)?.toInt() ?? 0,
    );
  }
}

String formatStorageBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  double val = bytes.toDouble();
  int idx = 0;
  while (val >= 1024 && idx < units.length - 1) {
    val /= 1024;
    idx++;
  }
  return '${val >= 10 || idx == 0 ? val.toStringAsFixed(0) : val.toStringAsFixed(1)} ${units[idx]}';
}
