import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../features/logging/models/log_entry.dart';
import '../../providers/app_logger_provider.dart';
import '../../../data/local/isar/isar_service.dart';
import '../../../data/local/isar/message_entity.dart';
import '../../../data/local/isar/session_entity.dart';

class LogsViewerScreen extends ConsumerStatefulWidget {
  const LogsViewerScreen({super.key});

  @override
  ConsumerState<LogsViewerScreen> createState() => _LogsViewerScreenState();
}

class _LogsViewerScreenState extends ConsumerState<LogsViewerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  LogLevel? _selectedLevel;
  bool _showWarning = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(allLogsProvider, (previous, next) {
      _scrollToBottom();
    });

    return PopScope(
      canPop: true,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Логи приложения'),
          elevation: 0,
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Текущие логи'),
              Tab(text: 'История'),
              Tab(text: 'Статистика'),
              Tab(text: 'Память'),
            ],
          ),
        ),
        body: _showWarning
            ? _buildWarningDialog(context)
            : TabBarView(
              controller: _tabController,
              children: [
                _buildCurrentLogs(context),
                _buildHistoryLogs(context),
                _buildStatistics(context),
                _buildMemoryTab(context),
              ],
            ),
      ),
    );
  }

  Widget _buildWarningDialog(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                border: Border.all(color: Colors.red, width: 2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.warning_rounded,
                    size: 64,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    '⚠️ ПРЕДУПРЕЖДЕНИЕ О КОНФИДЕНЦИАЛЬНОСТИ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Логи приложения содержат ЧУВСТВИТЕЛЬНЫЕ данные, включая:\n\n'
                      '• Токены аутентификации\n'
                      '• Персональные сообщения\n'
                      '• ID пользователей и контактов\n'
                      '• Информацию о подключениях\n'
                      '• Ошибки и stack traces\n\n'
                      'НИКОГДА не делитесь этими логами с третьими лицами!\n\n'
                      'Открывая этот экран, вы принимаете полную ответственность за любые риски, связанные с раскрытием этой информации.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                          label: const Text('Закрыть'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            setState(() => _showWarning = false);
                          },
                          icon: const Icon(Icons.check_circle),
                          label: const Text('Я принимаю риски'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentLogs(BuildContext context) {
    final logs = ref.watch(allLogsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Поиск логов...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onChanged: (value) {
                  setState(() {});
                },
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('Все', null),
                    _buildFilterChip('Debug', LogLevel.debug),
                    _buildFilterChip('Info', LogLevel.info),
                    _buildFilterChip('Warning', LogLevel.warning),
                    _buildFilterChip('Error', LogLevel.error),
                    _buildFilterChip('Critical', LogLevel.critical),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: logs.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.inbox,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Нет логов',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                   controller: _scrollController,
                   itemCount: logs.length,
                   itemBuilder: (context, index) {
                     final log = logs[logs.length - 1 - index]; // Новые в конце
                     if (_selectedLevel != null && log.level != _selectedLevel) {
                       return const SizedBox.shrink();
                     }
                     if (_searchController.text.isNotEmpty &&
                         !log.message
                             .toLowerCase()
                             .contains(_searchController.text.toLowerCase())) {
                       return const SizedBox.shrink();
                     }
                     return _buildLogTile(log);
                   },
                 ),
        ),
      ],
    );
  }

  Widget _buildHistoryLogs(BuildContext context) {
    final logs = ref.watch(allLogsProvider);

    if (logs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'История пуста',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    // Группируем логи по датам
    final Map<String, List<LogEntry>> logsByDate = {};
    for (final log in logs) {
      final dateStr = log.formattedDate;
      logsByDate.putIfAbsent(dateStr, () => []);
      logsByDate[dateStr]!.add(log);
    }

    return ListView.builder(
      itemCount: logsByDate.length,
      reverse: true,
      itemBuilder: (context, index) {
        final dates = logsByDate.keys.toList();
        final date = dates[index];
        final dateLogs = logsByDate[date]!;

        return ExpansionTile(
          title: Text(
            date,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text('${dateLogs.length} логов'),
          children: dateLogs
              .map((log) => Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: _buildLogTile(log),
                  ))
              .toList(),
        );
      },
    );
  }

  Widget _buildStatistics(BuildContext context) {
    final stats = ref.watch(logsStatsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatCard(
            'Всего логов',
            stats.totalLogs.toString(),
            Colors.blue,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Debug',
                  stats.debugLogs.toString(),
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Info',
                  stats.infoLogs.toString(),
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Warning',
                  stats.warningLogs.toString(),
                  Colors.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Error',
                  stats.errorLogs.toString(),
                  Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildStatCard(
            'Critical',
            stats.criticalLogs.toString(),
            Colors.deepOrange,
          ),
          const SizedBox(height: 12),
          _buildStatCard(
            'Серьезные (Error + Critical)',
            stats.severeLogs.toString(),
            Colors.red,
          ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          const Text(
            'Действия',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _exportLogs(context, 'json'),
              icon: const Icon(Icons.download),
              label: const Text('Экспортировать как JSON'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _exportLogs(context, 'text'),
              icon: const Icon(Icons.download),
              label: const Text('Экспортировать как текст'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _clearLogs(context),
              icon: const Icon(Icons.delete),
              label: const Text('Удалить все логи'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, LogLevel? level) {
    final isSelected = _selectedLevel == level;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedLevel = selected ? level : null;
          });
        },
      ),
    );
  }

  Widget _buildLogTile(LogEntry log) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ExpansionTile(
        title: Row(
          children: [
            Text(
              log.levelEmoji,
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    log.message,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    '${log.formattedTime} ${log.tag != null ? '• ${log.tag}' : ''}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.copy, size: 20),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: log.message));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Сообщение скопировано')),
                );
              },
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDetailRow('Уровень', log.levelName),
                _buildDetailRow('Время', '${log.formattedDate} ${log.formattedTime}'),
                if (log.tag != null) _buildDetailRow('Тег', log.tag!),
                if (log.stackTrace != null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Stack Trace:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      log.stackTrace!,
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
                if (log.metadata != null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Метаданные:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      log.metadata.toString(),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        border: Border.all(color: color, width: 1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportLogs(BuildContext context, String format) async {
    final logsNotifier = ref.read(allLogsProvider.notifier);
    final exportedData = await (format == 'json'
        ? logsNotifier.exportAsJson()
        : logsNotifier.exportAsText());

    // Копируем в буфер обмена
    await Clipboard.setData(ClipboardData(text: exportedData));

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Логи экспортированы и скопированы ($format)'),
      ),
    );
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _clearLogs(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удалить все логи?'),
        content: const Text(
          'Это действие нельзя отменить. Все логи будут удалены.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Удалить', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(allLogsProvider.notifier).clearAllLogs();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Логи удалены')),
      );
    }
  }

  Widget _buildMemoryTab(BuildContext context) {
    return _buildIsarExplorer();
  }

  Widget _buildIsarExplorer() {
    return FutureBuilder(
      future: _loadIsarData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Ошибка: ${snapshot.error}'));
        }
        final data = snapshot.data as Map<String, dynamic>;
        return ListView(
          children: data.entries.map((entry) {
            return ListTile(
              title: Text(entry.key),
              subtitle: Text(entry.value.toString()),
              trailing: IconButton(
                icon: const Icon(Icons.copy),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: '${entry.key}: ${entry.value}'));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Скопировано')),
                  );
                },
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Future<Map<String, dynamic>> _loadIsarData() async {
    final isar = IsarService.instance.isar;
    if (isar == null) return {'Status': 'Isar not initialized'};

    final data = <String, dynamic>{};

    // Показываем количество записей в каждой коллекции
    try {
      data['Messages Count'] = await isar.collection<MessageEntity>().count();
    } catch (e) {
      data['Messages Count'] = 'Error: $e';
    }

    try {
      data['Sessions Count'] = await isar.collection<SessionEntity>().count();
    } catch (e) {
      data['Sessions Count'] = 'Error: $e';
    }

    try {
      data['EncryptionKeys Count'] = await isar.collection<EncryptionKeyEntity>().count();
    } catch (e) {
      data['EncryptionKeys Count'] = 'Error: $e';
    }

    try {
      data['Devices Count'] = await isar.collection<DeviceEntity>().count();
    } catch (e) {
      data['Devices Count'] = 'Error: $e';
    }

    try {
      data['UserData Count'] = await isar.collection<UserDataEntity>().count();
    } catch (e) {
      data['UserData Count'] = 'Error: $e';
    }

    try {
      data['AuthTokens Count'] = await isar.collection<AuthTokenEntity>().count();
    } catch (e) {
      data['AuthTokens Count'] = 'Error: $e';
    }

    return data;
  }

}