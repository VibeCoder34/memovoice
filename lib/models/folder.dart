class Folder {
  final String id;
  final String name;
  final String parentPath;
  final DateTime createdAt;

  Folder({
    required this.id,
    required this.name,
    this.parentPath = '',
    required this.createdAt,
  });

  String get fullPath =>
      parentPath.isEmpty ? name : '$parentPath/$name';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'parent_path': parentPath,
        'created_at': createdAt.toIso8601String(),
      };

  factory Folder.fromJson(Map<String, dynamic> json) => Folder(
        id: json['id'] as String,
        name: json['name'] as String,
        parentPath: json['parent_path'] as String? ?? '',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now(),
      );
}
