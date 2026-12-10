import 'package:equatable/equatable.dart';

const savedRecommendationNameMaxLength = 120;

String normalizeSavedRecommendationName(String value) => String.fromCharCodes(
  value.trim().runes.take(savedRecommendationNameMaxLength),
);

class SavedRecommendation extends Equatable {
  const SavedRecommendation({
    required this.id,
    required this.name,
    required this.kind,
    required this.createdAt,
    required this.payload,
  });

  final String id;
  final String name;
  final String kind;
  final DateTime createdAt;
  final Map<String, dynamic> payload;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'kind': kind,
    'created_at': createdAt.toIso8601String(),
    'payload': payload,
  };

  factory SavedRecommendation.fromJson(Map<String, dynamic> json) {
    return SavedRecommendation(
      id: json['id'].toString(),
      name: json['name'].toString(),
      kind: json['kind'].toString(),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      payload: Map<String, dynamic>.from(json['payload'] as Map),
    );
  }

  @override
  List<Object?> get props => [id, name, kind, createdAt, payload];
}
