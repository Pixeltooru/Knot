import 'package:flutter/material.dart';

/// Кнопка входа/регистрации
class AuthButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool isLoading;
  final bool enabled;
  final double height;

  const AuthButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.enabled = true,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: FilledButton(
        onPressed: (isLoading || !enabled) ? null : onPressed,
        style: FilledButton.styleFrom(
          // Отключаем анимацию для предотвращения ошибок lerp
          animationDuration: Duration.zero,
        ),
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  inherit: false,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}

/// Текстовая кнопка для переходов между экранами
class AuthLinkButton extends StatelessWidget {
  final String text;
  final String linkText;
  final VoidCallback onPressed;

  const AuthLinkButton({
    super.key,
    required this.text,
    required this.linkText,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(inherit: false) ??
                const TextStyle(inherit: false),
          ),
          TextButton(
            onPressed: onPressed,
            style: TextButton.styleFrom(
              // Отключаем анимацию текста для предотвращения ошибок lerp
              animationDuration: Duration.zero,
            ),
            child: Text(
              linkText,
              style: theme.textTheme.labelLarge?.copyWith(
                inherit: false,
                color: theme.colorScheme.primary,
              ) ?? TextStyle(
                inherit: false,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Кнопка с иконкой для социальной авторизации
class SocialAuthButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isLoading;

  const SocialAuthButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton.icon(
      onPressed: isLoading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        // Отключаем анимацию для предотвращения ошибок lerp
        animationDuration: Duration.zero,
      ),
      icon: Icon(icon),
      label: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(inherit: false) ??
            const TextStyle(inherit: false),
      ),
    );
  }
}
