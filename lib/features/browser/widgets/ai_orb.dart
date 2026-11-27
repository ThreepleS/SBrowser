import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Floating AI assistant orb button
class AiOrb extends StatefulWidget {
  const AiOrb({super.key});

  @override
  State<AiOrb> createState() => _AiOrbState();
}

class _AiOrbState extends State<AiOrb> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Expanded AI tools panel
        if (_isExpanded)
          _AiToolsPanel(onClose: () => setState(() => _isExpanded = false))
              .animate()
              .slideY(begin: 0.3, end: 0, duration: 250.ms, curve: Curves.easeOut)
              .fadeIn(duration: 250.ms),

        if (_isExpanded) const SizedBox(height: 12),

        // Main orb button
        GestureDetector(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (_, child) {
              final pulse = _isExpanded ? 0.0 : _pulseController.value * 0.3;
              return Stack(
                alignment: Alignment.center,
                children: [
                  // Pulse ring
                  if (!_isExpanded)
                    Container(
                      width: 56 + pulse * 16,
                      height: 56 + pulse * 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.colorScheme.primary.withOpacity(0.15 - pulse * 0.15),
                      ),
                    ),
                  child!,
                ],
              );
            },
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.secondary,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withOpacity(0.4),
                    blurRadius: 20,
                    spreadRadius: _isExpanded ? 4 : 2,
                  ),
                ],
              ),
              child: Icon(
                _isExpanded ? Icons.close_rounded : Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AiToolsPanel extends StatelessWidget {
  const _AiToolsPanel({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 240,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withOpacity(0.95),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'AI Tools',
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 8),
          ..._aiTools.map((tool) => _AiToolTile(tool: tool)),
        ],
      ),
    );
  }
}

class _AiTool {
  const _AiTool({required this.icon, required this.label, required this.description});
  final IconData icon;
  final String label;
  final String description;
}

const _aiTools = [
  _AiTool(icon: Icons.summarize_rounded, label: 'Summarize', description: 'AI summary of this page'),
  _AiTool(icon: Icons.translate_rounded, label: 'Translate Page', description: 'Translate to your language'),
  _AiTool(icon: Icons.image_search_rounded, label: 'Visual Search', description: 'Select object to search'),
  _AiTool(icon: Icons.record_voice_over_rounded, label: 'Read Aloud', description: 'TTS for this page'),
  _AiTool(icon: Icons.chat_bubble_outline_rounded, label: 'Chat with Page', description: 'Ask AI about content'),
  _AiTool(icon: Icons.auto_fix_high_rounded, label: 'Generate Image', description: 'Create AI image'),
];

class _AiToolTile extends StatefulWidget {
  const _AiToolTile({required this.tool});
  final _AiTool tool;

  @override
  State<_AiToolTile> createState() => _AiToolTileState();
}

class _AiToolTileState extends State<_AiToolTile> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _isHovered
              ? theme.colorScheme.primary.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(
              widget.tool.icon,
              size: 18,
              color: _isHovered
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withOpacity(0.6),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.tool.label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    widget.tool.description,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
