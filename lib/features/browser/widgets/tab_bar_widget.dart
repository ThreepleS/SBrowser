import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/providers/tab_manager.dart';
import '../../../core/models/browser_tab.dart';

/// Horizontal scrollable tab bar (Desktop)
class TabBarWidget extends ConsumerWidget {
  const TabBarWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tabState = ref.watch(tabManagerProvider);
    final tabs = tabState.tabs;
    final activeId = tabState.activeTabId;

    return SizedBox(
      height: 38,
      child: Row(
        children: [
          const SizedBox(width: 8),
          // Scrollable tabs list
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 4),
              itemBuilder: (context, i) => _TabChip(
                tab: tabs[i],
                isActive: tabs[i].id == activeId,
                onTap: () => ref
                    .read(tabManagerProvider.notifier)
                    .switchToTab(tabs[i].id),
                onClose: () => ref
                    .read(tabManagerProvider.notifier)
                    .closeTab(tabs[i].id),
              ).animate().fadeIn(duration: 200.ms).slideX(begin: 0.1, end: 0),
            ),
          ),

          // New tab button
          const SizedBox(width: 8),
          _NewTabButton(
            onTap: () => ref.read(tabManagerProvider.notifier).openTab(),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _TabChip extends StatefulWidget {
  const _TabChip({
    required this.tab,
    required this.isActive,
    required this.onTap,
    required this.onClose,
  });

  final BrowserTab tab;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  State<_TabChip> createState() => _TabChipState();
}

class _TabChipState extends State<_TabChip> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = widget.isActive;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: isActive ? 200 : (_isHovered ? 190 : 180),
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isActive
                ? theme.colorScheme.primary.withOpacity(0.15)
                : (_isHovered
                    ? theme.colorScheme.surface.withOpacity(0.6)
                    : theme.colorScheme.surface.withOpacity(0.3)),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive
                  ? theme.colorScheme.primary.withOpacity(0.5)
                  : theme.colorScheme.outline.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              // Favicon
              _TabFavicon(favicon: widget.tab.favicon, isLoading: widget.tab.isLoading),
              const SizedBox(width: 8),

              // Title
              Expanded(
                child: Text(
                  widget.tab.title.isEmpty ? 'New Tab' : widget.tab.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isActive
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurface.withOpacity(0.6),
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                    fontSize: 12,
                  ),
                ),
              ),

              // Close button
              if (_isHovered || isActive)
                GestureDetector(
                  onTap: widget.onClose,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.onSurface.withOpacity(0.1),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 12,
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ).animate().fadeIn(duration: 150.ms),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabFavicon extends StatelessWidget {
  const _TabFavicon({this.favicon, required this.isLoading});

  final String? favicon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(
          strokeWidth: 1.5,
          color: Theme.of(context).colorScheme.primary,
        ),
      );
    }

    if (favicon != null) {
      return Image.network(
        favicon!,
        width: 14,
        height: 14,
        errorBuilder: (_, __, ___) => _defaultIcon(),
      );
    }

    return _defaultIcon();
  }

  Widget _defaultIcon() => Icon(
        Icons.language_rounded,
        size: 14,
        color: Colors.grey.shade600,
      );
}

class _NewTabButton extends StatefulWidget {
  const _NewTabButton({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_NewTabButton> createState() => _NewTabButtonState();
}

class _NewTabButtonState extends State<_NewTabButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _isHovered
                ? Theme.of(context).colorScheme.primary.withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
            ),
          ),
          child: Icon(
            Icons.add_rounded,
            size: 18,
            color: _isHovered
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).iconTheme.color,
          ),
        ),
      ),
    );
  }
}
