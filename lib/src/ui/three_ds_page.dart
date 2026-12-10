import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Outcome of the 3-D Secure challenge page.
enum ThreeDSOutcome {
  /// The gateway result URL was reached — check the payment status.
  completed,

  /// The user closed the page before completion.
  canceled,
}

/// 3-D Secure challenge page.
///
/// Flutter replacement of `WebViewActivity`: loads [threeDSUrl] in a
/// WebView with JavaScript enabled and finishes with
/// [ThreeDSOutcome.completed] once [resultUrl] is reached
/// (case-insensitive substring match, like the Android SDK).
class ThreeDSPage extends StatefulWidget {
  const ThreeDSPage({
    super.key,
    required this.threeDSUrl,
    required this.resultUrl,
    this.title = '3-D Secure',
    this.controllerFactory,
  });

  final String threeDSUrl;
  final String resultUrl;
  final String title;

  /// For tests: creates the [WebViewController] to use.
  @visibleForTesting
  final WebViewController Function()? controllerFactory;

  /// Pushes the page and returns the outcome
  /// ([ThreeDSOutcome.canceled] when popped without completion).
  static Future<ThreeDSOutcome> show(
    BuildContext context, {
    required String threeDSUrl,
    required String resultUrl,
    String title = '3-D Secure',
  }) async {
    final outcome = await Navigator.of(context).push<ThreeDSOutcome>(
      MaterialPageRoute(
        builder: (_) => ThreeDSPage(
          threeDSUrl: threeDSUrl,
          resultUrl: resultUrl,
          title: title,
        ),
        fullscreenDialog: true,
      ),
    );
    return outcome ?? ThreeDSOutcome.canceled;
  }

  /// Whether the loaded [url] signals 3-D Secure completion:
  /// case-insensitive substring match, like `WebViewActivity`.
  @visibleForTesting
  static bool matchesResultUrl(String url, String resultUrl) =>
      url.toLowerCase().contains(resultUrl.toLowerCase());

  @override
  State<ThreeDSPage> createState() => _ThreeDSPageState();
}

class _ThreeDSPageState extends State<ThreeDSPage> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = (widget.controllerFactory?.call() ?? WebViewController())
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 10; Mobile) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      )
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: _onPageFinished,
        onUrlChange: (change) {
          final url = change.url;
          if (url != null) _checkResultUrl(url);
        },
        onWebResourceError: (_) {
          if (mounted) setState(() => _isLoading = false);
        },
      ))
      ..loadRequest(Uri.parse(widget.threeDSUrl));
  }

  void _onPageFinished(String url) {
    if (!mounted) return;
    setState(() => _isLoading = false);
    _checkResultUrl(url);
  }

  void _checkResultUrl(String url) {
    if (!mounted || _finished) return;
    if (ThreeDSPage.matchesResultUrl(url, widget.resultUrl)) {
      _finished = true;
      Navigator.of(context).pop(ThreeDSOutcome.completed);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_finished) {
          Navigator.of(context).pop(ThreeDSOutcome.canceled);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () =>
                Navigator.of(context).pop(ThreeDSOutcome.canceled),
          ),
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_isLoading)
              const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }
}
