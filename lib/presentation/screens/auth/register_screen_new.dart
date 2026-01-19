import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'services/auth_form_service.dart';
import 'services/auth_logic_service.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_text_field.dart'; // Включает AuthPasswordField
import 'widgets/auth_buttons.dart';

class RegisterScreenNew extends ConsumerStatefulWidget {
  const RegisterScreenNew({super.key});

  @override
  ConsumerState<RegisterScreenNew> createState() => _RegisterScreenNewState();
}

class _RegisterScreenNewState extends ConsumerState<RegisterScreenNew> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _nicknameController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await AuthLogicService.register(
        context: context,
        ref: ref,
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
        name: _nameController.text.trim(),
        nickname: _nicknameController.text.trim(),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthHeader(
                      title: 'Регистрация',
                      subtitle: 'Создайте новый аккаунт',
                      animated: true,
                    ),
                    const SizedBox(height: 32),
                    AuthTextField(
                      controller: _phoneController,
                      label: 'Телефон',
                      hintText: '+79XXXXXXXXX',
                      icon: Icons.phone,
                      keyboardType: TextInputType.phone,
                      validator: AuthFormService.validatePhone,
                    ),
                    const SizedBox(height: 16),
                    AuthPasswordField(
                      controller: _passwordController,
                      label: 'Пароль',
                      hintText: 'Минимум 6 символов',
                      validator: AuthFormService.validatePassword,
                    ),
                    const SizedBox(height: 16),
                    AuthTextField(
                      controller: _nameController,
                      label: 'Имя',
                      icon: Icons.person,
                      validator: AuthFormService.validateName,
                    ),
                    const SizedBox(height: 16),
                    AuthTextField(
                      controller: _nicknameController,
                      label: 'Никнейм',
                      hintText: 'username',
                      icon: Icons.alternate_email,
                      validator: AuthFormService.validateNickname,
                      onFieldSubmitted: _register,
                    ),
                    const SizedBox(height: 16),
                    const SizedBox(height: 16),
                    AuthButton(
                      label: 'Зарегистрироваться',
                      isLoading: _isLoading,
                      onPressed: _register,
                    ),
                    const SizedBox(height: 16),
                    AuthLinkButton(
                      text: 'Уже есть аккаунт? ',
                      linkText: 'Войти',
                      onPressed: () => context.go('/login'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
