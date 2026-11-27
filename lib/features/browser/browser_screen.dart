import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/tab_manager.dart';
import 'widgets/address_bar.dart';
import 'widgets/tab_bar_widget.dart';
import 'widgets/web_view_stack.dart';
import 'widgets/ai_orb.dart';
import 'widgets/navigation_controls.dart';

class BrowserScreen extends ConsumerStatefulWidget {
  const BrowserScreen({super.key});

  @override
  ConsumerState<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends ConsumerState<BrowserScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _uiController;
  bool _isUiVisible = true;

  @override
  void initState() {
    super.initState();
    _uiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: 1.0,
    );
  }

  @override
  void dispose() {
    _uiController.dispose();
    super.dispose();
  }

  bool get _isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: _isDesktop ? _buildDesktopLayout() : _buildMobileLayout(),
    );
  }

  // ── Desktop Layout ─────────────────────────────────────────────────────────
  // [Tab bar on top] [Address bar + Nav controls] [WebView] [AI Orb floating]
  Widget _buildDesktopLayout() {
    return Column(
      children: [
        // Top chrome
        _GlassTopBar(
          child: Column(
            children: [
              const SizedBox(height: 8),
              const TabBarWidget(),
              const SizedBox(height: 8),
              Row(
                children: [
                  const SizedBox(width: 12),
                  const NavigationControls(),
                  const SizedBox(width: 12),
                  const Expanded(child: AddressBar()),
                  const SizedBox(width: 12),
                  _buildTopActions(),
                  const SizedBox(width: 12),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),

        // WebView area
        const Expanded(
          child: Stack(
            children: [
              WebViewStack(),
              // Floating AI Orb
              Positioned(
                right: 20,
                bottom: 20,
                child: AiOrb(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Mobile Layout ──────────────────────────────────────────────────────────
  // [WebView fills screen] [Bottom chrome: nav + address] [AI Orb]
  Widget _buildMobileLayout() {
    return Stack(
      children: [
        // WebView fills entire screen
        const WebViewStack(),

        // Top tab bar (compact, slides away on scroll)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AnimatedBuilder(
            animation: _uiController,
            builder: (_, __) => Transform.translate(
              offset: Offset(0, -60 * (1 - _uiController.value)),
              child: _GlassTopBar(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Row(
                      children: [
                        const Expanded(child: AddressBar()),
                        const SizedBox(width: 8),
                        _buildTabCount(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Bottom navigation bar
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: AnimatedBuilder(
            animation: _uiController,
            builder: (_, __) => Transform.translate(
              offset: Offset(0, 80 * (1 - _uiController.value)),
              child: _GlassBottomBar(),
            ),
          ),
        ),

        // AI Orb
        const Positioned(
          right: 16,
          bottom: 90,
          child: AiOrb(),
        ),
      ],
    );
  }

  Widget _buildTopActions() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ActionButton(
          icon: Icons.extension_rounded,
          tooltip: 'Extensions',
          onTap: () {},
        ),
        const SizedBox(width: 4),
        _ActionButton(
          icon: Icons.account_circle_rounded,
          tooltip: 'Account & Sync',
          onTap: () {},
        ),
        const SizedBox(width: 4),
        _ActionButton(
          icon: Icons.more_vert_rounded,
          tooltip: 'Menu',
          onTap: () {},
        ),
      ],
    );
  }

  Widget _buildTabCount() {
    final tabState = ref.watch(tabManagerProvider);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        border: Border.all(
          color: Theme.of(context).colorScheme.primary,
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Text(
          '${tabState.tabs.length}',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

// ── Shared Glass Components ────────────────────────────────────────────────

class _GlassTopBar extends StatelessWidget {
  const _GlassTopBar({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withOpacity(0.85),
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
          ),
        ),
      ),
      child: child,
    );
  }
}

class _GlassBottomBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withOpacity(0.92),
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              const NavigationControls(compact: true),
              _ActionButton(
                icon: Icons.bookmark_border_rounded,
                tooltip: 'Bookmarks',
                onTap: () {},
              ),
              _ActionButton(
                icon: Icons.tab_rounded,
                tooltip: 'Tabs',
                onTap: () {},
              ),
              _ActionButton(
                icon: Icons.menu_rounded,
                tooltip: 'Menu',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          child: Icon(icon, size: 20, color: Theme.of(context).iconTheme.color),
        ),
      ),
    );
  }
}
