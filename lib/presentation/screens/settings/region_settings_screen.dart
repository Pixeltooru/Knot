import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../config_fallback.dart';
import '../../../core/theme/flyer_theme.dart';
import '../../../core/utils/logger.dart';

/// Экран выбора сервера
class ServerSettingsScreen extends ConsumerStatefulWidget {
  const ServerSettingsScreen({super.key});

  @override
  ConsumerState<ServerSettingsScreen> createState() => _ServerSettingsScreenState();
}

class _ServerSettingsScreenState extends ConsumerState<ServerSettingsScreen> {
  int? _selectedServerIndex;
  bool _isLoading = true;
  Map<int, int> _serverPings = {};
  bool _isMeasuringPing = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentServer();
  }

  void _loadCurrentServer() {
    _selectedServerIndex = ConfigFallback.selectedServerIndex;
    _loadCachedPings();
    _isLoading = false;
    if (mounted) setState(() {});
    AppLogger.i('Current server loaded: $_selectedServerIndex', 'Server');
  }

  void _loadCachedPings() {
    for (int i = 0; i < ConfigFallback.servers.length; i++) {
      final cachedPing = ConfigFallback.getCachedPing(i);
      if (cachedPing != null) {
        _serverPings[i] = cachedPing;
      }
    }
  }

  Future<void> _measurePings() async {
    if (_isMeasuringPing) return;

    setState(() => _isMeasuringPing = true);

    try {
      final results = await ConfigFallback.pingAllServers();
      if (mounted) {
        setState(() => _serverPings = results);
      }
    } catch (e) {
      AppLogger.e('Failed to measure pings', 'ServerSettings', e);
    } finally {
      if (mounted) {
        setState(() => _isMeasuringPing = false);
      }
    }
  }

  Future<void> _selectServer(int serverIndex) async {
    await ConfigFallback.setSelectedServer(serverIndex);
    
    if (!mounted) return;
    
    setState(() => _selectedServerIndex = serverIndex);

    final server = ConfigFallback.servers[serverIndex];
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Выбран сервер: ${server.name}'),
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: 'OK',
          onPressed: () {},
        ),
      ),
    );

    AppLogger.i('Server changed to: ${server.name}', 'Server');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Сервер подключения'),
        actions: [
          TextButton.icon(
            onPressed: _isMeasuringPing ? null : _measurePings,
            icon: _isMeasuringPing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh, size: 16),
            label: Text(_isMeasuringPing ? 'Измерение...' : 'Пинг'),
            style: TextButton.styleFrom(
              foregroundColor: FlyerTheme.primaryBlue,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Info Card
                Card(
                  color: FlyerTheme.info.withValues(alpha: 0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: FlyerTheme.info,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Выберите сервер для подключения. Изменения вступят в силу при следующем входе в приложение.',
                            style: TextStyle(
                              fontSize: 14,
                              color: FlyerTheme.neutral700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Server Cards
                ...List.generate(ConfigFallback.servers.length, (index) {
                  final server = ConfigFallback.servers[index];
                  final isSelected = _selectedServerIndex == index ||
                      (_selectedServerIndex == null && index == 0);
                  final ping = _serverPings[index];

                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index < ConfigFallback.servers.length - 1 ? 12 : 0,
                    ),
                    child: _buildServerCard(
                      server: server,
                      index: index,
                      isSelected: isSelected,
                      ping: ping,
                    ),
                  );
                }),
              ],
            ),
    );
  }

  Widget _buildServerCard({
    required ServerConfig server,
    required int index,
    required bool isSelected,
    required int? ping,
  }) {
    return InkWell(
      onTap: () => _selectServer(index),
      borderRadius: BorderRadius.circular(FlyerTheme.radiusMedium),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? FlyerTheme.primaryBlue.withValues(alpha: 0.05)
              : Colors.white,
          borderRadius: BorderRadius.circular(FlyerTheme.radiusMedium),
          border: Border.all(
            color: isSelected ? FlyerTheme.primaryBlue : FlyerTheme.neutral200,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected ? FlyerTheme.shadowMedium : FlyerTheme.shadowSmall,
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isSelected
                    ? FlyerTheme.primaryBlue.withValues(alpha: 0.1)
                    : FlyerTheme.neutral100,
                borderRadius: BorderRadius.circular(FlyerTheme.radiusSmall),
              ),
              child: const Center(
                child: Icon(
                  Icons.dns,
                  size: 28,
                  color: FlyerTheme.neutral600,
                ),
              ),
            ),

            const SizedBox(width: 16),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    server.name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? FlyerTheme.primaryBlue
                          : FlyerTheme.neutral900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    server.httpBase,
                    style: const TextStyle(
                      fontSize: 14,
                      color: FlyerTheme.neutral500,
                    ),
                  ),
                ],
              ),
            ),

            // Ping indicator
            if (ping != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _getPingColor(ping),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  ping == 9999 ? 'N/A' : '${ping}ms',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ],

            // Check icon
            if (isSelected) ...[
              const SizedBox(width: 8),
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: FlyerTheme.primaryBlue,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color _getPingColor(int ping) {
    if (ping == 9999) return Colors.grey;
    if (ping < 100) return Colors.green;
    if (ping < 300) return Colors.orange;
    return Colors.red;
  }
}
