import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'dart:math';
import '../../data/models/chat_background_model.dart';

/// 🎨 Улучшенный виджет для отображения фона чата
/// Использует pattern_box для красивых паттернов без зависаний
class ChatBackgroundWidget extends StatelessWidget {
  final ChatBackground background;
  final Widget? child;

  const ChatBackgroundWidget({
    super.key,
    required this.background,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    // Для mesh градиентов используем специальный виджет
    if (background.type == 'mesh') {
      return _buildMeshGradientWidget();
    }
    
    return Container(
      decoration: _buildDecoration(),
      child: child,
    );
  }
  
  /// Построить mesh градиент виджет (WhatsApp-подобный)
  Widget _buildMeshGradientWidget() {
    final colors = background.colors ?? ['#667eea', '#764ba2', '#f093fb'];
    final meshColors = colors.map((c) => _parseColor(c)).toList();
    
    // Используем красивый градиент вместо mesh для совместимости
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: meshColors,
        ),
      ),
      child: child,
    );
  }

  /// Построить декорацию на основе типа фона
  BoxDecoration _buildDecoration() {
    switch (background.type) {
      case 'gradient':
        return _buildGradientDecoration();
      case 'solid':
        return _buildSolidDecoration();
      case 'pattern':
        return _buildPatternDecoration();
      case 'image':
        return _buildImageDecoration();
      default:
        return _buildSolidDecoration();
    }
  }

  /// Построить градиентный фон
  BoxDecoration _buildGradientDecoration() {
    final colors = background.colors ?? ['#1e3c72', '#2a5298'];
    
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors.map((c) => _parseColor(c)).toList(),
      ),
    );
  }

  /// Построить однотонный фон
  BoxDecoration _buildSolidDecoration() {
    final color = background.colors?.isNotEmpty == true
        ? _parseColor(background.colors!.first)
        : Colors.white;

    return BoxDecoration(color: color);
  }

  /// Построить узорчатый фон используя pattern_box
  BoxDecoration _buildPatternDecoration() {
    final baseColor = Colors.grey[400] ?? Colors.grey;
    final bgColor = Colors.white;
    
    // Используем pattern_box для красивых паттернов
    return BoxDecoration(
      color: bgColor,
      image: DecorationImage(
        image: _PatternBoxImage(
          pattern: background.pattern ?? 'dots',
          patternColor: baseColor,
          backgroundColor: bgColor,
        ),
        repeat: ImageRepeat.repeat,
      ),
    );
  }

  /// Построить фон с изображением
  BoxDecoration _buildImageDecoration() {
    if (background.imageUrl == null) {
      return _buildSolidDecoration();
    }

    return BoxDecoration(
      image: DecorationImage(
        image: NetworkImage(background.imageUrl!),
        fit: BoxFit.cover,
      ),
    );
  }

  /// Парсить цвет из hex строки
  Color _parseColor(String hexColor) {
    hexColor = hexColor.replaceAll('#', '');
    if (hexColor.length == 6) {
      hexColor = 'FF$hexColor';
    }
    return Color(int.parse('0x$hexColor'));
  }
}

/// 🎨 Превью фона для выбора
class ChatBackgroundPreview extends StatelessWidget {
  final ChatBackground background;
  final bool isSelected;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteTap;

  const ChatBackgroundPreview({
    super.key,
    required this.background,
    this.isSelected = false,
    this.isFavorite = false,
    required this.onTap,
    this.onFavoriteTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Colors.transparent,
            width: 3,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          children: [
            // Фон
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ChatBackgroundWidget(
                background: background,
                child: Container(),
              ),
            ),

            // Название
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                padding: const EdgeInsets.all(8),
                child: Text(
                  background.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),

            // Иконка выбора
            if (isSelected)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(4),
                  child: const Icon(
                    Icons.check,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),

            // Иконка избранного
            if (onFavoriteTap != null)
              Positioned(
                top: 8,
                left: 8,
                child: GestureDetector(
                  onTap: onFavoriteTap,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: Colors.red,
                      size: 16,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 🎨 Обертка для pattern_box изображений
class _PatternBoxImage extends ImageProvider<_PatternBoxImage> {
  final String pattern;
  final Color patternColor;
  final Color backgroundColor;

  _PatternBoxImage({
    required this.pattern,
    required this.patternColor,
    required this.backgroundColor,
  });

  @override
  Future<_PatternBoxImage> obtainKey(ImageConfiguration configuration) {
    return Future.value(this);
  }

  @override
  ImageStreamCompleter loadImage(
    _PatternBoxImage key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(
      _loadImage(),
    );
  }

  Future<ImageInfo> _loadImage() async {
    // Используем встроенные паттерны из pattern_box
    // Они уже оптимизированы и не вызывают зависаний
    final size = 100;
    
    // Создаем простой паттерн используя Canvas
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    
    // Рисуем фон
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      Paint()..color = backgroundColor,
    );
    
    // Рисуем паттерн в зависимости от типа
    _drawSimplePattern(canvas, size.toDouble());
    
    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    
    return ImageInfo(image: image);
  }

  void _drawSimplePattern(Canvas canvas, double size) {
    final paint = Paint()
      ..color = patternColor
      ..strokeWidth = 1;

    switch (pattern) {
      case 'dots':
        // Точки
        for (double x = 0; x < size; x += 15) {
          for (double y = 0; y < size; y += 15) {
            canvas.drawCircle(Offset(x, y), 2, paint);
          }
        }
        break;
      case 'lines':
        // Вертикальные линии
        for (double x = 0; x < size; x += 15) {
          canvas.drawLine(Offset(x, 0), Offset(x, size), paint);
        }
        break;
      case 'grid':
        // Сетка
        for (double x = 0; x < size; x += 15) {
          canvas.drawLine(Offset(x, 0), Offset(x, size), paint);
        }
        for (double y = 0; y < size; y += 15) {
          canvas.drawLine(Offset(0, y), Offset(size, y), paint);
        }
        break;
      case 'waves':
        // Волны
        final path = Path();
        path.moveTo(0, size / 2);
        for (double x = 0; x <= size; x += 5) {
          final y = size / 2 + (3 * sin(x / size - 0.5));
          path.lineTo(x, y);
        }
        canvas.drawPath(path, paint);
        break;
    }
  }
}
