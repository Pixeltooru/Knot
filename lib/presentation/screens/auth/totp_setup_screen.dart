import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../core/api/totp_api.dart';
import '../../../core/api/api_manager.dart';
import '../../../core/utils/logger.dart';

/// Экран настройки двухфакторной аутентификации (2FA)
class TOTPSetupScreen extends ConsumerStatefulWidget {
  const TOTPSetupScreen({super.key});

  @override
  ConsumerState<TOTPSetupScreen> createState() => _TOTPSetupScreenState();
}

class _TOTPSetupScreenState extends ConsumerState<TOTPSetupScreen> {
  final _totpController = TextEditingController();
  bool _isLoading = false;
  bool _isVerifying = false;
  bool _setupCompleted = false;
  
  // Данные для настройки 2FA
  String? _qrCode;
  String? _secret;
  List<String>? _backupCodes;
  // String? _provisioningUri; // TODO: Use when implementing full TOTP functionality

  @override
  void initState() {
    super.initState();
    _initTOTPSetup();
  }

  @override
  void dispose() {
    _totpController.dispose();
    super.dispose();
  }

  Future<void> _initTOTPSetup() async {
    setState(() => _isLoading = true);
    
    try {
      final apiManager = ApiManager();
      await apiManager.initialize();
      final totpApi = TOTPApi(apiCore: apiManager.apiCore);
      
      final result = await totpApi.setupTOTP();
      
      if (result['ok'] == true) {
        final data = result['data'] as Map<String, dynamic>;
        setState(() {
          _qrCode = data['qr_code'];
          _secret = data['secret'];
          _backupCodes = List<String>.from(data['backup_codes'] ?? []);
          // _provisioningUri = data['provisioning_uri']; // TODO: Use when needed
          _isLoading = false;
        });
        
        AppLogger.i('✅ TOTP setup data received', 'TOTPSetup');
      } else {
        throw Exception(result['message'] ?? 'Failed to setup TOTP');
      }
    } catch (e) {
      AppLogger.e('Failed to setup TOTP: $e', 'TOTPSetup');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка настройки 2FA: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _verifyTOTP() async {
    final token = _totpController.text.trim();
    
    if (token.length != 6 || !RegExp(r'^\d{6}$').hasMatch(token)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Введите 6-значный TOTP код'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isVerifying = true);

    try {
      final apiManager = ApiManager();
      await apiManager.initialize();
      final totpApi = TOTPApi(apiCore: apiManager.apiCore);
      
      final result = await totpApi.verifyAndEnableTOTP(token);
      
      if (result['ok'] == true) {
        setState(() {
          _setupCompleted = true;
          _isVerifying = false;
        });
        
        AppLogger.i('✅ TOTP enabled successfully', 'TOTPSetup');
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('2FA успешно активирована!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception(result['message'] ?? 'Failed to verify TOTP');
      }
    } catch (e) {
      AppLogger.e('Failed to verify TOTP: $e', 'TOTPSetup');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка активации 2FA: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
      setState(() => _isVerifying = false);
    }
  }

  void _showBackupCodes() {
    if (_backupCodes == null || _backupCodes!.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Резервные коды'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Сохраните эти коды в безопасном месте. '
                'Они понадобятся, если вы потеряете доступ к приложению 2FA.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _backupCodes!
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
            onPressed: () {
              Navigator.pop(context);
              if (mounted) {
                Navigator.pop(context); // Закрываем экран настройки
              }
            },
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
          onPressed: () {
            if (!_setupCompleted) {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? _buildLoadingState()
            : _setupCompleted
                ? _buildSuccessState()
                : _buildSetupState(),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Настройка двухфакторной аутентификации...'),
        ],
      ),
    );
  }

  Widget _buildSetupState() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Инструкции
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Инструкция по настройке 2FA',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '1. Установите приложение для двухфакторной аутентификации:',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/google-authenticator.svg',
                        width: 24,
                        height: 24,
                      ),
                      const SizedBox(width: 8),
                      const Text('Google Authenticator'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/authy.svg',
                        width: 24,
                        height: 24,
                      ),
                      const SizedBox(width: 8),
                      const Text('Authy'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '2. Отсканируйте QR код ниже',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '3. Введите 6-значный код из приложения',
                    style: TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // QR код
          if (_qrCode != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'QR код для сканирования',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    // В реальной реализации здесь будет отображение QR кода
                    // Пока используем заглушку
                    Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          _qrCode != null ? 'QR Code' : 'Loading...',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Или введите секретный ключ вручную:',
                      style: TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      _secret ?? '',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Поле ввода TOTP кода
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Введите TOTP код',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _totpController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      hintText: '000000',
                      border: OutlineInputBorder(),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isVerifying ? null : _verifyTOTP,
                      child: _isVerifying
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Активировать 2FA'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Резервные коды
          if (_backupCodes != null && _backupCodes!.isNotEmpty)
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
                      'Эти коды можно использовать для входа, если вы потеряете доступ к приложению 2FA.',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _backupCodes!
                          .map((code) => Chip(
                                label: Text(code),
                                backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSuccessState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.security, size: 64, color: Colors.green),
          const SizedBox(height: 16),
          const Text(
            '2FA успешно активирована!',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text(
            'Ваш аккаунт теперь защищен двухфакторной аутентификацией.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: _showBackupCodes,
            child: const Text('Показать резервные коды'),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }
}