class Calculation {
  final String id;
  final String expression;
  final double result;
  final DateTime createdAt;
  final String? imageUrl;

  Calculation({
    required this.id,
    required this.expression,
    required this.result,
    required this.createdAt,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      'expression': expression,
      'result': result,
      'createdAt': createdAt.millisecondsSinceEpoch,
      if (imageUrl != null) 'imageUrl': imageUrl,
    };
  }

  factory Calculation.fromMap(String id, Map<dynamic, dynamic> map) {
    final timestamp = map['createdAt'];

    return Calculation(
      id: id,
      expression: map['expression']?.toString() ?? '',
      result: (map['result'] as num?)?.toDouble() ?? 0.0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        timestamp is num ? timestamp.toInt() : 0,
      ),
      imageUrl: map['imageUrl']?.toString(),
    );
  }
}
