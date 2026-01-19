import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:url_launcher/url_launcher.dart';

/// WebView экран для открытия внешних ссылок
/// Используется как fallback для неизвестных deep link маршрутов
class WebViewScreen extends StatefulWidget {
  final String url;
  final String title;

  const WebViewScreen({
    super.key,
    required this.url,
    this.title = 'WebView',
  });

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _webViewController;
  bool _isLoading = true;
  String _currentTitle = '';
  bool _canGoBack = false;
  bool _canGoForward = false;

  @override
  void initState() {
    super.initState();
    _currentTitle = widget.title;
    _initializeWebView();
  }

  void _initializeWebView() {
    if (defaultTargetPlatform == TargetPlatform.windows) {
      // Для Windows используем url_launcher fallback (webview_windows требует сложной настройки)
      _launchExternalURL(widget.url);
      return;
    } else {
      // Используем webview_flutter для других платформ
      _initializeFlutterWebView();
    }
  }

  void _initializeFlutterWebView() {
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            // Разрешаем навигацию в том же домене
            final uri = Uri.parse(request.url);
            final originalUri = Uri.parse(widget.url);
            
            if (uri.host == originalUri.host) {
              return NavigationDecision.navigate;
            }
            
            // Для внешних ссылок открываем в браузере
            _launchExternalURL(request.url);
            return NavigationDecision.prevent;
          },
          onPageStarted: (String url) {
            setState(() => _isLoading = true);
          },
          onPageFinished: (String url) async {
            setState(() => _isLoading = false);
            
            // Получаем заголовок страницы
            final title = await _webViewController.getTitle();
            if (title != null && title.isNotEmpty) {
              setState(() => _currentTitle = title);
            }
            
            // Проверяем возможность навигации
            final canGoBack = await _webViewController.canGoBack();
            final canGoForward = await _webViewController.canGoForward();
            setState(() {
              _canGoBack = canGoBack;
              _canGoForward = canGoForward;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  // Windows WebView удален - используем url_launcher fallback
  // webview_windows требует сложной настройки и не стабилен

  Future<void> _launchExternalURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Не удалось открыть ссылку: $url'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Для Windows открываем в браузере и показываем сообщение
    if (defaultTargetPlatform == TargetPlatform.windows) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_currentTitle),
          backgroundColor: Theme.of(context).colorScheme.surface,
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.open_in_browser,
                  size: 80,
                  color: Colors.blue,
                ),
                const SizedBox(height: 16),
                Text(
                  'Ссылка открыта в браузере',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.url,
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => _launchExternalURL(widget.url),
                  child: const Text('Открыть снова'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Для других платформ показываем WebView внутри приложения
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentTitle),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_canGoBack)
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () async {
                if (await _webViewController.canGoBack()) {
                  await _webViewController.goBack();
                }
              },
            ),
          if (_canGoForward)
            IconButton(
              icon: const Icon(Icons.arrow_forward),
              onPressed: () async {
                if (await _webViewController.canGoForward()) {
                  await _webViewController.goForward();
                }
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _webViewController.reload(),
          ),
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            onPressed: () => _launchExternalURL(widget.url),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _webViewController),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
