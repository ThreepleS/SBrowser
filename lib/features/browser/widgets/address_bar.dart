import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/providers/tab_manager.dart';
import '../../../core/config/app_config.dart';

/// Smart address bar with search + URL detection
class AddressBar extends ConsumerStatefulWidget {
  const AddressBar({super.key});

  @override
  ConsumerState<AddressBar> createState() => _AddressBarState();
}

class _AddressBarState extends ConsumerState<AddressBar> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    setState(() => _isFocused = _focusNode.hasFocus);
    if (_focusNode.hasFocus) {
      // Select all text when focused
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  void _navigate(String input) {
    _focusNode.unfocus();
    final url = _resolveUrl(input.trim());
    ref.read(tabManagerProvider.notifier).openTab(url: url);
    _controller.text = url;
  }

  String _resolveUrl(String input) {
    if (input.isEmpty) return AppConfig.defaultHomepage;

    // Already a valid URL
    if (input.startsWith('http://') || input.startsWith('https://')) {
      return input;
    }

    // Looks like a domain (contains dot, no spaces)
    final looksLikeDomain = input.contains('.') && !input.contains(' ');
    if (looksLikeDomain) return 'https://$input';

    // Treat as a search query
    return '${AppConfig.defaultSearchEngine}${Uri.encodeQueryComponent(input)}';
  }

  @override
  Widget build(BuildContext context) {
    final activeTab = ref.watch(tabManagerProvider).activeTab;

    // Sync address bar with active tab URL
    if (!_isFocused && activeTab != null && _controller.text != activeTab.url) {
      _controller.text = _formatUrl(activeTab.url);
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      height: 36,
      decoration: BoxDecoration(
        color: _isFocused
            ? Theme.of(context).colorScheme.surface
            : Theme.of(context).colorScheme.surface.withOpacity(0.6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _isFocused
              ? Theme.of(context).colorScheme.primary.withOpacity(0.7)
              : Theme.of(context).colorScheme.outline.withOpacity(0.25),
          width: _isFocused ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 10),

          // Security / site icon
          _SecurityIcon(url: activeTab?.url),

          const SizedBox(width: 8),

          // Input field
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 13),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
              onSubmitted: _navigate,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
            ),
          ),

          // Clear / Refresh button
          if (_isFocused && _controller.text.isNotEmpty)
            _BarIconButton(
              icon: Icons.close_rounded,
              onTap: () {
                _controller.clear();
                setState(() {});
              },
            ).animate().fadeIn(duration: 150.ms)
          else if (!_isFocused)
            _BarIconButton(
              icon: activeTab?.isLoading == true
                  ? Icons.close_rounded
                  : Icons.refresh_rounded,
              onTap: () {
                // TODO: refresh or stop loading
              },
            ),

          const SizedBox(width: 4),
        ],
      ),
    );
  }

  String _formatUrl(String url) {
    if (url == 'about:blank') return '';
    return url
        .replaceFirst('https://', '')
        .replaceFirst('http://', '')
        .replaceFirst('www.', '');
  }
}

class _SecurityIcon extends StatelessWidget {
  const _SecurityIcon({this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final isSecure = url?.startsWith('https') ?? false;
    return Icon(
      isSecure ? Icons.lock_rounded : Icons.lock_open_rounded,
      size: 14,
      color: isSecure
          ? Colors.greenAccent.shade400
          : Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
    );
  }
}

class _BarIconButton extends StatelessWidget {
  const _BarIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, size: 15, color: Theme.of(context).iconTheme.color),
      ),
    );
  }
}
