import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/flyer_theme.dart';
import 'services/auth_form_service.dart';
import 'services/auth_logic_service.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_text_field.dart'; // Включает AuthPasswordField
import 'widgets/auth_buttons.dart';


class LoginScreenNew extends ConsumerStatefulWidget {
  const LoginScreenNew({super.key});

  @override
  ConsumerState<LoginScreenNew> createState() => _LoginScreenNewState();
}

class _LoginScreenNewState extends ConsumerState<LoginScreenNew> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  String _loadingMessage = 'Выполняется вход...';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkSessionState();
      }
    });
  }

  void _checkSessionState() {
    if (!mounted) return;
    
    AuthLogicService.checkSessionState(
      context: context,
      ref: ref,
      onSessionExpired: _handleSessionExpired,
    );
  }

  Future<void> _handleSessionExpired() async {
    if (!mounted) return;
    
    await AuthLogicService.handleSessionExpired(
      context: context,
      ref: ref,
      onManualLogin: () {},
      onAutoLogin: _tryLoginWithSavedCredentials,
    );
  }

  Future<void> _tryLoginWithSavedCredentials() async {
    setState(() {
      _isLoading = true;
      _loadingMessage = 'Автоматический вход...';
    });
    
    try {
      await AuthLogicService.autoLogin(
        context: context,
        ref: ref,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _loadingMessage = 'Выполняется вход...';
    });

    try {
      // Обновляем сообщение по мере прогресса
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      setState(() => _loadingMessage = 'Проверка данных...');
      
      await AuthLogicService.login(
        context: context,
        ref: ref,
        identifier: _identifierController.text.trim(),
        password: _passwordController.text,
      );
      
      // Если вход успешен, показываем сообщение перед переходом
      if (!mounted) return;
      setState(() => _loadingMessage = 'Загрузка профиля...');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Основной контент
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  FlyerTheme.primaryBlue.withValues(alpha: 0.1),
                  FlyerTheme.secondaryPurple.withValues(alpha: 0.1),
                ],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(FlyerTheme.space24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AuthHeader(
                            title: 'Добро пожаловать!',
                            subtitle: 'Войдите в свой аккаунт',
                            animated: true,
                          ),
                          const SizedBox(height: FlyerTheme.space40),
                          AuthTextField(
                            controller: _identifierController,
                            label: 'ID или телефон',
                            icon: Icons.person,
                            keyboardType: TextInputType.text,
                            validator: AuthFormService.validateIdentifier,
                            enabled: !_isLoading,
                          ),
                          const SizedBox(height: 16),
                          AuthPasswordField(
                            controller: _passwordController,
                            label: 'Пароль',
                            validator: AuthFormService.validatePassword,
                            onFieldSubmitted: _isLoading ? null : _login,
                            enabled: !_isLoading,
                          ),
                          const SizedBox(height: 24),
                          AuthButton(
                            label: 'Войти',
                            isLoading: _isLoading,
                            onPressed: _login,
                          ),
                          const SizedBox(height: 16),
                          const SizedBox(height: 8),
                          const SizedBox(height: 16),
                          AuthLinkButton(
                            text: 'Нет аккаунта? ',
                            linkText: 'Создать',
                            onPressed: _isLoading ? () {} : () => context.go('/register'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          // Полноэкранный лоадер
          if (_isLoading)
            _buildFullScreenLoader(),
        ],
      ),
    );
  }

  /// Полноэкранный лоадер с анимацией
  Widget _buildFullScreenLoader() {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: FlyerTheme.primaryBlue.withValues(alpha: 0.3),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Анимированный индикатор загрузки
              SizedBox(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                  strokeWidth: 4,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    FlyerTheme.primaryBlue,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Сообщение о загрузке
              Text(
                _loadingMessage,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Пожалуйста, подождите...',
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
