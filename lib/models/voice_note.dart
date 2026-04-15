import 'smart_action.dart';

class VoiceNote {
  final String id;
  String transcript;
  String summary;
  String category;
  List<String> tags;
  List<SmartAction> actions;
  String folderPath;
  DateTime createdAt;
  DateTime updatedAt;
  int audioLengthSeconds;
  String? audioFilePath;
  bool isFavorite;

  VoiceNote({
    required this.id,
    required this.transcript,
    required this.summary,
    required this.category,
    required this.tags,
    this.actions = const [],
    this.folderPath = 'Uncategorized',
    required this.createdAt,
    required this.updatedAt,
    this.audioLengthSeconds = 0,
    this.audioFilePath,
    this.isFavorite = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'transcript': transcript,
        'summary': summary,
        'category': category,
        'tags': tags,
        'actions': actions.map((a) => a.toJson()).toList(),
        'folder_path': folderPath,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'audio_length_seconds': audioLengthSeconds,
        'audio_file_path': audioFilePath,
        'is_favorite': isFavorite,
      };

  factory VoiceNote.fromJson(Map<String, dynamic> json) => VoiceNote(
        id: json['id'] as String,
        transcript: json['transcript'] as String? ?? '',
        summary: json['summary'] as String? ?? '',
        category: json['category'] as String? ?? 'PERSONAL',
        tags: (json['tags'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        actions: (json['actions'] as List<dynamic>?)
                ?.map((a) => SmartAction.fromJson(a as Map<String, dynamic>))
                .toList() ??
            (json['smart_actions'] as List<dynamic>?)
                ?.map((a) => SmartAction.fromJson(a as Map<String, dynamic>))
                .toList() ??
            [],
        folderPath: json['folder_path'] as String? ?? 'Uncategorized',
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '') ??
            DateTime.now(),
        audioLengthSeconds: json['audio_length_seconds'] as int? ??
            json['audio_duration_seconds'] as int? ??
            0,
        audioFilePath: json['audio_file_path'] as String?,
        isFavorite: json['is_favorite'] as bool? ?? false,
      );

  VoiceNote copyWith({
    String? transcript,
    String? summary,
    String? category,
    List<String>? tags,
    List<SmartAction>? actions,
    String? folderPath,
    DateTime? updatedAt,
    bool? isFavorite,
  }) =>
      VoiceNote(
        id: id,
        transcript: transcript ?? this.transcript,
        summary: summary ?? this.summary,
        category: category ?? this.category,
        tags: tags ?? this.tags,
        actions: actions ?? this.actions,
        folderPath: folderPath ?? this.folderPath,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        audioLengthSeconds: audioLengthSeconds,
        audioFilePath: audioFilePath,
        isFavorite: isFavorite ?? this.isFavorite,
      );
}
