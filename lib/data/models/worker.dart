class Worker {
  final int? id;
  final String name;
  final String? phone;
  final String? photoPath;
  final bool isActive;
  final DateTime createdAt;

  const Worker({
    this.id,
    required this.name,
    this.phone,
    this.photoPath,
    this.isActive = true,
    required this.createdAt,
  });

  Worker copyWith({String? name, String? phone, String? photoPath}) => Worker(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        photoPath: photoPath ?? this.photoPath,
        isActive: isActive,
        createdAt: createdAt,
      );

  factory Worker.fromMap(Map<String, Object?> m) => Worker(
        id: m['id'] as int,
        name: m['name'] as String,
        phone: m['phone'] as String?,
        photoPath: m['photo_path'] as String?,
        isActive: (m['is_active'] as int) == 1,
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'phone': phone,
        'photo_path': photoPath,
        'is_active': isActive ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };
}
