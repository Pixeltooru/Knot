// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/chat_background_model.dart';
import '../../../presentation/providers/chat_background_provider.dart';
import '../../../presentation/widgets/chat_background_widget.dart';
import '../../../core/utils/logger.dart';

/// Экран настроек чатов
class ChatSettingsScreen extends ConsumerStatefulWidget {
  const ChatSettingsScreen({super.key});

  @override
  ConsumerState<ChatSettingsScreen> createState() =>
      _ChatSettingsScreenState();
}

class _ChatSettingsScreenState extends ConsumerState<ChatSettingsScreen> {
  bool _enterToSend = false;
  bool _autoDownloadMedia = true;
  String _textSize = 'medium';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройки чатов'),
      ),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Enter для отправки'),
            subtitle: const Text('Отправлять сообщение по нажатию Enter'),
            value: _enterToSend,
            onChanged: (value) => setState(() => _enterToSend = value),
          ),
          SwitchListTile(
            title: const Text('Автозагрузка медиа'),
            subtitle: const Text('Автоматически загружать изображения и видео'),
            value: _autoDownloadMedia,
            onChanged: (value) => setState(() => _autoDownloadMedia = value),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.format_size),
            title: const Text('Размер текста'),
            subtitle: Text(_getTextSizeLabel(_textSize)),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showTextSizeDialog,
          ),
          ListTile(
            leading: const Icon(Icons.wallpaper),
            title: const Text('Фон чата'),
            subtitle: const Text('Выбрать фоновое изображение'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showBackgroundSelector(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.backup),
            title: const Text('Резервное копирование'),
            subtitle: const Text('Настроить автоматическое резервное копирование'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  String _getTextSizeLabel(String size) {
    switch (size) {
      case 'small':
        return 'Маленький';
      case 'medium':
        return 'Средний';
      case 'large':
        return 'Большой';
      default:
        return 'Средний';
    }
  }

  void _showTextSizeDialog() {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Размер текста'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                title: const Text('Маленький'),
                value: 'small',
                selected: _textSize == 'small',
                onChanged: (value) {
                  setState(() => _textSize = value!);
                  setDialogState(() {});
                  Navigator.pop(context);
                },
              ),
              RadioListTile<String>(
                title: const Text('Средний'),
                value: 'medium',
                selected: _textSize == 'medium',
                onChanged: (value) {
                  setState(() => _textSize = value!);
                  setDialogState(() {});
                  Navigator.pop(context);
                },
              ),
              RadioListTile<String>(
                title: const Text('Большой'),
                value: 'large',
                selected: _textSize == 'large',
                onChanged: (value) {
                  setState(() => _textSize = value!);
                  setDialogState(() {});
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Показать селектор фонов чата
  void _showBackgroundSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => BackgroundSelectorSheet(),
    );
  }
}

/// 🎨 Лист для выбора фона чата
class BackgroundSelectorSheet extends ConsumerWidget {
  const BackgroundSelectorSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backgroundState = ref.watch(chatBackgroundProvider);
    final backgroundNotifier = ref.watch(chatBackgroundProvider.notifier);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Column(
        children: [
          // Заголовок
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Выберите фон чата',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(),

          // Вкладки типов фонов
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DefaultTabController(
              length: 4,
              child: Column(
                children: [
                  TabBar(
                    tabs: const [
                      Tab(text: 'Mesh 🎨'),
                      Tab(text: 'Градиенты'),
                      Tab(text: 'Однотонные'),
                      Tab(text: 'Узоры'),
                    ],
                    labelColor: Theme.of(context).colorScheme.primary,
                    unselectedLabelColor: Colors.grey,
                  ),
                  SizedBox(
                    height: 400,
                    child: TabBarView(
                      children: [
                        // Mesh градиенты (WhatsApp-подобные)
                        _buildBackgroundGrid(
                          context,
                          ref,
                          ChatBackgrounds.meshGradients,
                          backgroundState.selectedBackgroundId,
                          backgroundNotifier,
                          scrollController,
                        ),
                        // Градиенты
                        _buildBackgroundGrid(
                          context,
                          ref,
                          ChatBackgrounds.gradients,
                          backgroundState.selectedBackgroundId,
                          backgroundNotifier,
                          scrollController,
                        ),
                        // Однотонные
                        _buildBackgroundGrid(
                          context,
                          ref,
                          ChatBackgrounds.solids,
                          backgroundState.selectedBackgroundId,
                          backgroundNotifier,
                          scrollController,
                        ),
                        // Узоры
                        _buildBackgroundGrid(
                          context,
                          ref,
                          ChatBackgrounds.patterns,
                          backgroundState.selectedBackgroundId,
                          backgroundNotifier,
                          scrollController,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Построить сетку фонов
  Widget _buildBackgroundGrid(
    BuildContext context,
    WidgetRef ref,
    List<ChatBackground> backgrounds,
    String selectedId,
    ChatBackgroundNotifier notifier,
    ScrollController scrollController,
  ) {
    return GridView.builder(
      controller: scrollController,
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: backgrounds.length,
      itemBuilder: (context, index) {
        final background = backgrounds[index];
        final isSelected = background.id == selectedId;

        return ChatBackgroundPreview(
          background: background,
          isSelected: isSelected,
          onTap: () async {
            await notifier.selectBackground(background.id);
            AppLogger.i('✅ Background selected: ${background.name}', 'ChatSettings');
          },
          onFavoriteTap: () async {
            await notifier.toggleFavorite(background.id);
          },
        );
      },
    );
  }
}
