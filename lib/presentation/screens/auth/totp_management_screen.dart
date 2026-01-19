import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api/totp_api.dart';
import '../../../core/api/api_manager.dart';
import '../../../core/utils/logger.dart';

/// Экран управления двухфакторной аутентификацией
class TOTPManagementScreen extends ConsumerStatefulWidget {
  const TOTPManagementScreen({super.key});

  @override
  ConsumerState<TOTPManagementScreen> createState() => _TOTPManagementScreenState();
}

class _TOTPManagementScreenState extends ConsumerState<TOTPManagementScreen> {
  bool _isLoading = false;
  bool _isEnabling = false;
  bool _isDisabling = false;
  
  // Статус 2FA
  bool _isEnabled = false;
  bool _isConfigured = false;
  int _backupCodesCount = 0;

  @override
  void initState() {
    super.initState();
    _loadTOTPStatus();
  }

  Future<void> _loadTOTPStatus() async {
    setState(() => _isLoading = true);
    
    try {
      final apiManager = ApiManager();
      await apiManager.initialize();
      final totpApi = TOTPApi(apiCore: apiManager.apiCore);
      
      final result = await totpApi.getTOTPStatus();
      
      if (result['ok'] == true) {
        setState(() {
          _isEnabled = result['enabled'] ?? false;
          _isConfigured = result['configured'] ?? false;
          _backupCodesCount = result['backup_codes_count'] ?? 0;
          _isLoading = false;
        });
      } else {
        throw Exception(result['message'] ?? 'Failed to get TOTP status');
      }
    } catch (e) {
      AppLogger.e('Failed to load TOTP status: $e', 'TOTPManagement');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка загрузки статуса 2FA: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _enableTOTP() async {
    setState(() => _isEnabling = true);
    
    try {
      // Переходим на экран настройки 2FA
      if (mounted) {
        context.push('/totp/setup');
      }
    } catch (e) {
      AppLogger.e('Failed to enable TOTP: $e', 'TOTPManagement');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка активации 2FA: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isEnabling = false);
    }
  }

  Future<void> _disableTOTP() async {
    showDialog(
      context: context,
      builder: (context) => _TOTPDisableDialog(
        onConfirm: (token, backupCode) => _confirmDisableTOTP(token, backupCode),
      ),
    );
  }

  Future<void> _confirmDisableTOTP(String? token, String? backupCode) async {
    setState(() => _isDisabling = true);
    
    try {
      final apiManager = ApiManager();
      await apiManager.initialize();
      final totpApi = TOTPApi(apiCore: apiManager.apiCore);
      
      final result = await totpApi.disableTOTP(token: token, backupCode: backupCode);
      
      if (result['ok'] == true) {
        setState(() {
          _isEnabled = false;
          _isConfigured = false;
          _backupCodesCount = 0;
          _isDisabling = false;
        });
        
        AppLogger.i('✅ TOTP disabled successfully', 'TOTPManagement');
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('2FA успешно отключена'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context); // Закрываем диалог
        }
      } else {
        throw Exception(result['message'] ?? 'Failed to disable TOTP');
      }
    } catch (e) {
      AppLogger.e('Failed to disable TOTP: $e', 'TOTPManagement');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка отключения 2FA: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _isDisabling = false);
    }
  }

  Future<void> _regenerateBackupCodes() async {
    setState(() => _isLoading = true);
    
    try {
      final apiManager = ApiManager();
      await apiManager.initialize();
      final totpApi = TOTPApi(apiCore: apiManager.apiCore);
      
      final result = await totpApi.regenerateBackupCodes();
      
      if (result['ok'] == true) {
        final newCodes = result['backup_codes'] as List<dynamic>?;
        if (newCodes != null && newCodes.isNotEmpty) {
          _showBackupCodesDialog(newCodes.cast<String>());
        }
        
        setState(() {
          _backupCodesCount = result['count'] ?? 0;
          _isLoading = false;
        });
        
        AppLogger.i('✅ Backup codes regenerated', 'TOTPManagement');
      } else {
        throw Exception(result['message'] ?? 'Failed to regenerate backup codes');
      }
    } catch (e) {
      AppLogger.e('Failed to regenerate backup codes: $e', 'TOTPManagement');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка генерации резервных кодов: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  void _showBackupCodesDialog(List<String> codes) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Новые резервные коды'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Сохраните эти коды в безопасном месте. '
                'Старые резервные коды больше не будут работать.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: codes
                    .map((code) => Chip(
                          label: Text(code),
                          backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                        ))
                    .toList(),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Готово'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Двухфакторная аутентификация'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Статус 2FA
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Статус двухфакторной аутентификации',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Icon(
                                _isEnabled ? Icons.security : Icons.security_outlined,
                                color: _isEnabled ? Colors.green : Colors.grey,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _isEnabled ? 'Активирована' : 'Не активирована',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: _isEnabled ? Colors.green : Colors.grey,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (_isConfigured)
                            Text(
                              'Настроена: Да',
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                          if (_backupCodesCount > 0)
                            Text(
                              'Резервных кодов: $_backupCodesCount',
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Действия
                  if (!_isEnabled)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Активировать 2FA',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Для активации 2FA вам нужно установить приложение для двухфакторной аутентификации и отсканировать QR код.',
                              style: TextStyle(fontSize: 14),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _isEnabling ? null : _enableTOTP,
                                child: _isEnabling
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Text('Настроить 2FA'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Column(
                      children: [
                        // Регенерация резервных кодов
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Резервные коды',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Резервные коды можно использовать для входа, если вы потеряете доступ к приложению 2FA.',
                                  style: TextStyle(fontSize: 14),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: _isLoading ? null : _regenerateBackupCodes,
                                    child: const Text('Сгенерировать новые резервные коды'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Отключение 2FA
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Отключить 2FA',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Для отключения 2FA вам нужно подтвердить текущий TOTP код или резервный код.',
                                  style: TextStyle(fontSize: 14),
                                ),
                                const SizedBox(height: 16),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: _isDisabling ? null : _disableTOTP,
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: Colors.red),
                                      foregroundColor: Colors.red,
                                    ),
                                    child: _isDisabling
                                        ? const SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          )
                                        : const Text('Отключить 2FA'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}

/// Диалог для подтверждения отключения 2FA
class _TOTPDisableDialog extends StatefulWidget {
  final Future<void> Function(String?, String?) onConfirm;

  const _TOTPDisableDialog({required this.onConfirm});

  @override
  State<_TOTPDisableDialog> createState() => _TOTPDisableDialogState();
}

class _TOTPDisableDialogState extends State<_TOTPDisableDialog> {
  final _totpController = TextEditingController();
  final _backupCodeController = TextEditingController();
  bool _isConfirming = false;

  @override
  void dispose() {
    _totpController.dispose();
    _backupCodeController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final totpToken = _totpController.text.trim();
    final backupCode = _backupCodeController.text.trim();

    if (totpToken.isEmpty && backupCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Введите TOTP код или резервный код'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isConfirming = true);

    try {
      await widget.onConfirm(totpToken.isNotEmpty ? totpToken : null, backupCode.isNotEmpty ? backupCode : null);
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isConfirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Отключить 2FA'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Для отключения 2FA введите TOTP код или резервный код:'),
          const SizedBox(height: 16),
          TextField(
            controller: _totpController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'TOTP код (6 цифр)',
              border: OutlineInputBorder(),
              counterText: '',
            ),
          ),
          const SizedBox(height: 8),
          const Text('или'),
          const SizedBox(height: 8),
          TextField(
            controller: _backupCodeController,
            decoration: const InputDecoration(
              labelText: 'Резервный код',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: _isConfirming ? null : _confirm,
          child: _isConfirming
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Подтвердить'),
        ),
      ],
    );
  }
}