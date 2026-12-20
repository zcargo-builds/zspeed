import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

const kPaymentReturnUrlPrefix = 'https://z-speed.web.app/payment/return';

class CheckoutWebviewPage extends StatefulWidget {
  final String endpointUrl;
  final Map<String, String> signedFields;
  final void Function(String attemptId, Uri returnUri)? onReturn;
  final String returnUrlPrefix;

  const CheckoutWebviewPage({
    super.key,
    required this.endpointUrl,
    required this.signedFields,
    this.onReturn,
    this.returnUrlPrefix = kPaymentReturnUrlPrefix,
  });

  @override
  State<CheckoutWebviewPage> createState() => _CheckoutWebviewPageState();
}

class _CheckoutWebviewPageState extends State<CheckoutWebviewPage> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController();
    _setupWebview();
  }

  void _setupWebview() {
    _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    _controller.setNavigationDelegate(
      NavigationDelegate(
        onPageStarted: (url) {
          setState(() => _isLoading = true);
          if (_isReturnUrl(url)) {
            final uri = Uri.parse(url);
            final attemptId = widget.signedFields['transaction_uuid'] ?? '';
            widget.onReturn?.call(attemptId, uri);
            Navigator.of(context).pop();
          }
        },
        onPageFinished: (url) {
          setState(() => _isLoading = false);
        },
        onNavigationRequest: (request) {
          if (_isReturnUrl(request.url)) {
            final uri = Uri.parse(request.url);
            final attemptId = widget.signedFields['transaction_uuid'] ?? '';
            widget.onReturn?.call(attemptId, uri);
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ),
    );

    final html = _buildAutoSubmitHtml();
    _controller.loadHtmlString(html, baseUrl: widget.endpointUrl);
  }

  bool _isReturnUrl(String url) {
    return url.startsWith(widget.returnUrlPrefix);
  }

  String _buildAutoSubmitHtml() {
    final fields = widget.signedFields.entries
        .map((e) =>
            '<input type="hidden" name="${_escapeHtml(e.key)}" value="${_escapeHtml(e.value)}">')
        .join('\n        ');

    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Processing Payment...</title>
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
      display: flex;
      justify-content: center;
      align-items: center;
      height: 100vh;
      margin: 0;
      background: #f5f5f5;
    }
    .container {
      text-align: center;
    }
    .spinner {
      width: 48px;
      height: 48px;
      border: 4px solid #e0e0e0;
      border-top-color: #FF6B35;
      border-radius: 50%;
      animation: spin 1s linear infinite;
      margin: 0 auto 24px;
    }
    @keyframes spin {
      to { transform: rotate(360deg); }
    }
    p {
      color: #666;
      font-size: 16px;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="spinner"></div>
    <p>Redirecting to secure payment...</p>
  </div>
  <form id="paymentForm" action="${_escapeHtml(widget.endpointUrl)}" method="POST">
    $fields
  </form>
  <script>
    document.getElementById('paymentForm').submit();
  </script>
</body>
</html>
''';
  }

  String _escapeHtml(String value) {
    return value
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Secure Payment'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 1,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(
                color: Color(0xFFF35535),
              ),
            ),
        ],
      ),
    );
  }
}
