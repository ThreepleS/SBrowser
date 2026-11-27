import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/tab_manager.dart';

/// Renders the correct WebView depending on platform
class WebViewStack extends ConsumerWidget {
  const WebViewStack({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabState = ref.watch(tabManagerProvider);
    final tabs = tabState.tabs;
    final activeId = tabState.activeTabId;

    if (tabs.isEmpty) return const _EmptyState();

    // Stack all WebViews, show only active one
    return Stack(
      children: tabs.map((tab) {
        final isActive = tab.id == activeId;
        return Offstage(
          offstage: !isActive,
          child: _PlatformWebView(
            key: ValueKey(tab.id),
            tabId: tab.id,
            url: tab.url,
          ),
        );
      }).toList(),
    );
  }
}

class _PlatformWebView extends ConsumerStatefulWidget {
  const _PlatformWebView({
    super.key,
    required this.tabId,
    required this.url,
  });

  final String tabId;
  final String url;

  @override
  ConsumerState<_PlatformWebView> createState() => _PlatformWebViewState();
}

class _PlatformWebViewState extends ConsumerState<_PlatformWebView> {
  bool get _isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  @override
  Widget build(BuildContext context) {
    if (widget.url == 'about:blank') return const _NewTabPage();

    // Platform-specific WebView
    if (_isDesktop) {
      return _WindowsWebView(tabId: widget.tabId, url: widget.url);
    } else {
      return _AndroidWebView(tabId: widget.tabId, url: widget.url);
    }
  }
}

// ── Windows WebView (WebView2) ──────────────────────────────────────────────
class _WindowsWebView extends ConsumerWidget {
  const _WindowsWebView({required this.tabId, required this.url});
  final String tabId;
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // TODO: integrate webview_windows package
    // final controller = WebviewController();
    // return Webview(controller);
    
    // Placeholder until Flutter + webview_windows is configured
    return _WebViewPlaceholder(url: url);
  }
}

// ── Android WebView (InAppWebView) ─────────────────────────────────────────
class _AndroidWebView extends ConsumerWidget {
  const _AndroidWebView({required this.tabId, required this.url});
  final String tabId;
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // TODO: integrate flutter_inappwebview package
    // return InAppWebView(
    //   initialUrlRequest: URLRequest(url: WebUri(url)),
    //   ...
    // );
    
    return _WebViewPlaceholder(url: url);
  }
}

// ── Placeholder (before WebView packages are configured) ────────────────────
class _WebViewPlaceholder extends StatelessWidget {
  const _WebViewPlaceholder({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0D0D12),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.language_rounded,
                size: 64, color: Colors.white.withOpacity(0.1)),
            const SizedBox(height: 16),
            Text(
              url,
              style: TextStyle(
                color: Colors.white.withOpacity(0.3),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'WebView — настройка на следующем шаге',
              style: TextStyle(
                color: Colors.white.withOpacity(0.15),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── New Tab Page ────────────────────────────────────────────────────────────
class _NewTabPage extends StatelessWidget {
  const _NewTabPage();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF0D0D12),
            theme.colorScheme.primary.withOpacity(0.05),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Logo
            ShaderMask(
              shaderCallback: (bounds) => LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.secondary,
                ],
              ).createShader(bounds),
              child: const Text(
                'SBrowser',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: -2,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your AI-powered browser',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withOpacity(0.4),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const _NewTabPage();
  }
}
