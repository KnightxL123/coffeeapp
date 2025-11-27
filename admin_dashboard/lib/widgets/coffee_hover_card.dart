import 'package:flutter/material.dart';

/// A reusable hover wrapper that provides a smooth "floating" effect
/// without causing flicker or layout changes.
///
/// Key anti-flicker strategies:
/// - Fixed outer size (no layout reflows)
/// - Transform.translate for lift (doesn't change hit area)
/// - Only animates safe properties (shadow, color)
class CoffeeHoverCard extends StatefulWidget {
  final Widget child;
  final Color baseColor;
  final Color hoverColor;
  final double liftOffset;
  final Duration duration;

  const CoffeeHoverCard({
    super.key,
    required this.child,
    this.baseColor = const Color(0xFFFFF8F0), // cream
    this.hoverColor = const Color(0xFFFFF8F0), // same by default
    this.liftOffset = -4.0, // negative = move up
    this.duration = const Duration(milliseconds: 180),
  });

  @override
  State<CoffeeHoverCard> createState() => _CoffeeHoverCardState();
}

class _CoffeeHoverCardState extends State<CoffeeHoverCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: TweenAnimationBuilder<double>(
        duration: widget.duration,
        curve: Curves.easeOut,
        tween: Tween<double>(
          begin: 0.0,
          end: _isHovered ? 1.0 : 0.0,
        ),
        builder: (context, value, child) {
          return Transform.translate(
            offset: Offset(0, widget.liftOffset * value),
            child: Container(
              decoration: BoxDecoration(
                color: Color.lerp(widget.baseColor, widget.hoverColor, value),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.brown.withOpacity(0.08 + (0.12 * value)),
                    blurRadius: 4 + (12 * value),
                    offset: Offset(0, 2 + (4 * value)),
                  ),
                ],
              ),
              child: child,
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Hover wrapper specifically for search bars with subtle shadow effect
class CoffeeHoverSearchBar extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const CoffeeHoverSearchBar({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 150),
  });

  @override
  State<CoffeeHoverSearchBar> createState() => _CoffeeHoverSearchBarState();
}

class _CoffeeHoverSearchBarState extends State<CoffeeHoverSearchBar> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: widget.duration,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: _isHovered
              ? [
                  BoxShadow(
                    color: const Color(0xFFD7B68A).withOpacity(0.15), // amber shadow
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : const [],
        ),
        child: widget.child,
      ),
    );
  }
}
