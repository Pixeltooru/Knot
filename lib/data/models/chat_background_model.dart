import 'package:equatable/equatable.dart';

/// 🎨 Модель фона для чата
class ChatBackground extends Equatable {
  final String id;
  final String name;
  final String description;
  final String type; // 'gradient', 'image', 'solid', 'pattern'
  final String? imageUrl; // Для типа 'image'
  final List<String>? colors; // Для типа 'gradient' или 'solid'
  final String? pattern; // Для типа 'pattern'
  final bool isDefault;
  final bool isFavorite;
  final DateTime? addedAt;

  const ChatBackground({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    this.imageUrl,
    this.colors,
    this.pattern,
    this.isDefault = false,
    this.isFavorite = false,
    this.addedAt,
  });

  /// Копирование с изменениями
  ChatBackground copyWith({
    String? id,
    String? name,
    String? description,
    String? type,
    String? imageUrl,
    List<String>? colors,
    String? pattern,
    bool? isDefault,
    bool? isFavorite,
    DateTime? addedAt,
  }) {
    return ChatBackground(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      imageUrl: imageUrl ?? this.imageUrl,
      colors: colors ?? this.colors,
      pattern: pattern ?? this.pattern,
      isDefault: isDefault ?? this.isDefault,
      isFavorite: isFavorite ?? this.isFavorite,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  /// Конвертация в JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type,
      'image_url': imageUrl,
      'colors': colors,
      'pattern': pattern,
      'is_default': isDefault,
      'is_favorite': isFavorite,
      'added_at': addedAt?.toIso8601String(),
    };
  }

  /// Создание из JSON
  factory ChatBackground.fromJson(Map<String, dynamic> json) {
    return ChatBackground(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Unknown',
      description: json['description'] as String? ?? '',
      type: json['type'] as String? ?? 'solid',
      imageUrl: json['image_url'] as String?,
      colors: List<String>.from(json['colors'] as List? ?? []),
      pattern: json['pattern'] as String?,
      isDefault: json['is_default'] as bool? ?? false,
      isFavorite: json['is_favorite'] as bool? ?? false,
      addedAt: json['added_at'] != null
          ? DateTime.tryParse(json['added_at'] as String)
          : null,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    type,
    imageUrl,
    colors,
    pattern,
    isDefault,
    isFavorite,
    addedAt,
  ];
}

/// 📦 Встроенные фоны для чатов
class ChatBackgrounds {
  /// Mesh градиенты (WhatsApp-подобные)
  static final List<ChatBackground> meshGradients = [
    ChatBackground(
      id: 'mesh_1',
      name: 'Голубой рассвет',
      description: 'Мягкий голубой mesh градиент',
      type: 'mesh',
      colors: ['#667eea', '#764ba2', '#f093fb'],
      isDefault: true,
    ),
    ChatBackground(
      id: 'mesh_2',
      name: 'Закат',
      description: 'Теплый оранжево-розовый mesh',
      type: 'mesh',
      colors: ['#fa709a', '#fee140', '#30cfd0'],
    ),
    ChatBackground(
      id: 'mesh_3',
      name: 'Лесная свежесть',
      description: 'Зеленый mesh градиент',
      type: 'mesh',
      colors: ['#11998e', '#38ef7d', '#a8edea'],
    ),
    ChatBackground(
      id: 'mesh_4',
      name: 'Ночь',
      description: 'Темный фиолетовый mesh',
      type: 'mesh',
      colors: ['#0f0c29', '#302b63', '#24243e'],
    ),
    ChatBackground(
      id: 'mesh_5',
      name: 'Морская волна',
      description: 'Голубой mesh градиент',
      type: 'mesh',
      colors: ['#0093E9', '#80D0C7', '#00d4ff'],
    ),
    ChatBackground(
      id: 'mesh_6',
      name: 'Розовая мечта',
      description: 'Нежный розово-фиолетовый mesh',
      type: 'mesh',
      colors: ['#ff6e7f', '#bfe9ff', '#f093fb'],
    ),
  ];

  /// Градиентные фоны
  static final List<ChatBackground> gradients = [
    ChatBackground(
      id: 'gradient_1',
      name: 'Синий закат',
      description: 'Красивый градиент от синего к оранжевому',
      type: 'gradient',
      colors: ['#1e3c72', '#2a5298'],
      isDefault: true,
    ),
    ChatBackground(
      id: 'gradient_2',
      name: 'Лесной закат',
      description: 'Зелено-оранжевый градиент',
      type: 'gradient',
      colors: ['#134e5e', '#71b280'],
    ),
    ChatBackground(
      id: 'gradient_3',
      name: 'Ночное небо',
      description: 'Темный градиент для ночного режима',
      type: 'gradient',
      colors: ['#0f0c29', '#302b63', '#24243e'],
    ),
    ChatBackground(
      id: 'gradient_4',
      name: 'Розовый рассвет',
      description: 'Нежный розово-фиолетовый градиент',
      type: 'gradient',
      colors: ['#ff6e7f', '#bfe9ff'],
    ),
    ChatBackground(
      id: 'gradient_5',
      name: 'Тропический закат',
      description: 'Яркий оранжево-розовый градиент',
      type: 'gradient',
      colors: ['#ff6b6b', '#ee5a6f', '#c44569'],
    ),
    ChatBackground(
      id: 'gradient_6',
      name: 'Морская волна',
      description: 'Голубой градиент как морская волна',
      type: 'gradient',
      colors: ['#0093E9', '#80D0C7'],
    ),
    ChatBackground(
      id: 'gradient_7',
      name: 'Фиолетовая мечта',
      description: 'Мягкий фиолетово-голубой градиент',
      type: 'gradient',
      colors: ['#667eea', '#764ba2'],
    ),
    ChatBackground(
      id: 'gradient_8',
      name: 'Зеленый лес',
      description: 'Натуральный зеленый градиент',
      type: 'gradient',
      colors: ['#11998e', '#38ef7d'],
    ),
  ];

  /// Однотонные фоны
  static final List<ChatBackground> solids = [
    ChatBackground(
      id: 'solid_1',
      name: 'Белый',
      description: 'Чистый белый фон',
      type: 'solid',
      colors: ['#FFFFFF'],
    ),
    ChatBackground(
      id: 'solid_2',
      name: 'Светло-серый',
      description: 'Мягкий светло-серый фон',
      type: 'solid',
      colors: ['#F5F5F5'],
    ),
    ChatBackground(
      id: 'solid_3',
      name: 'Темно-серый',
      description: 'Темный серый фон',
      type: 'solid',
      colors: ['#2C2C2C'],
    ),
    ChatBackground(
      id: 'solid_4',
      name: 'Светло-голубой',
      description: 'Нежный голубой фон',
      type: 'solid',
      colors: ['#E3F2FD'],
    ),
    ChatBackground(
      id: 'solid_5',
      name: 'Светло-зеленый',
      description: 'Мягкий зеленый фон',
      type: 'solid',
      colors: ['#E8F5E9'],
    ),
    ChatBackground(
      id: 'solid_6',
      name: 'Светло-розовый',
      description: 'Нежный розовый фон',
      type: 'solid',
      colors: ['#FCE4EC'],
    ),
  ];

  /// Узорчатые фоны
  static final List<ChatBackground> patterns = [
    ChatBackground(
      id: 'pattern_1',
      name: 'Точки',
      description: 'Узор из точек',
      type: 'pattern',
      pattern: 'dots',
    ),
    ChatBackground(
      id: 'pattern_2',
      name: 'Линии',
      description: 'Узор из линий',
      type: 'pattern',
      pattern: 'lines',
    ),
    ChatBackground(
      id: 'pattern_3',
      name: 'Сетка',
      description: 'Узор из сетки',
      type: 'pattern',
      pattern: 'grid',
    ),
    ChatBackground(
      id: 'pattern_4',
      name: 'Волны',
      description: 'Узор из волн',
      type: 'pattern',
      pattern: 'waves',
    ),
  ];

  /// Все встроенные фоны
  static List<ChatBackground> getAll() {
    return [...meshGradients, ...gradients, ...solids, ...patterns];
  }

  /// Получить фон по ID
  static ChatBackground? getById(String id) {
    try {
      return getAll().firstWhere((bg) => bg.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Получить фон по умолчанию
  static ChatBackground getDefault() {
    return meshGradients.first;
  }
}
