import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Back / Forward / Home navigation controls
class NavigationControls extends ConsumerWidget {
  const NavigationControls({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _NavButton(icon: Icons.arrow_back_ios_new_rounded, onTap: () {}),
          _NavButton(icon: Icons.arrow_forward_ios_rounded, onTap: () {}),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _NavButton(icon: Icons.arrow_back_ios_new_rounded, tooltip: 'Back', onTap: () {}),
        const SizedBox(width: 2),
        _NavButton(icon: Icons.arrow_forward_ios_rounded, tooltip: 'Forward', onTap: () {}),
        const SizedBox(width: 2),
        _NavButton(icon: Icons.home_rounded, tooltip: 'Home', onTap: () {}),
      ],
    );
  }
}

class _NavButton extends StatefulWidget {
  const _NavButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.enabled = true,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool enabled;

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final btn = MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: _isHovered && widget.enabled
                ? theme.colorScheme.surface.withOpacity(0.8)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            widget.icon,
            size: 16,
            color: widget.enabled
                ? (_isHovered
                    ? theme.colorScheme.primary
                    : theme.iconTheme.color)
                : theme.disabledColor,
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: btn);
    }
    return btn;
  }
}
