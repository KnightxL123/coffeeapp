import 'package:flutter/material.dart';

/// Reusable skeleton loader widgets for loading states
class SkeletonLoaders {
  static const _baseColor = Color(0xFFE0D6CC); // Light brown tint
  static const _highlightColor = Color(0xFFF5F0EB);

  /// A simple skeleton card with rounded corners
  static Widget card({
    double? width,
    double height = 80,
    double borderRadius = 16,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: _baseColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }

  /// A skeleton line (for text placeholders)
  static Widget line({
    double widthFraction = 1.0,
    double height = 16,
    double borderRadius = 8,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        double? width;
        if (constraints.maxWidth.isFinite) {
          final factor = widthFraction <= 0
              ? 0.0
              : (widthFraction > 1.0 ? 1.0 : widthFraction);
          width = constraints.maxWidth * factor;
        }

        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: _baseColor,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        );
      },
    );
  }

  /// A skeleton circle (for avatars/icons)
  static Widget circle({double size = 40}) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: _baseColor,
        shape: BoxShape.circle,
      ),
    );
  }

  /// Summary card skeleton (matches admin dashboard cards)
  static Widget summaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              circle(size: 32),
              card(width: 60, height: 28, borderRadius: 8),
            ],
          ),
          const SizedBox(height: 12),
          line(widthFraction: 0.6, height: 14),
        ],
      ),
    );
  }

  /// Order/product list item skeleton
  static Widget listItem({double height = 100}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          card(width: 56, height: 56, borderRadius: 12),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                line(widthFraction: 0.7, height: 16),
                const SizedBox(height: 8),
                line(widthFraction: 0.5, height: 12),
              ],
            ),
          ),
          card(width: 24, height: 24, borderRadius: 6),
        ],
      ),
    );
  }

  /// Chart bar skeleton
  static Widget chartBar({double barWidth = 100}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          card(width: 60, height: 20, borderRadius: 4),
          const SizedBox(width: 12),
          card(width: barWidth, height: 24, borderRadius: 4),
          const SizedBox(width: 8),
          card(width: 50, height: 14, borderRadius: 4),
        ],
      ),
    );
  }

  /// Table row skeleton
  static Widget tableRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(flex: 3, child: line(height: 14)),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: line(height: 14)),
          const SizedBox(width: 16),
          Expanded(flex: 1, child: line(height: 14)),
          const SizedBox(width: 16),
          Expanded(flex: 1, child: line(height: 14)),
        ],
      ),
    );
  }

  /// Product card skeleton (for grid views)
  static Widget productCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image placeholder
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: _baseColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                line(widthFraction: 0.8, height: 16),
                const SizedBox(height: 8),
                line(widthFraction: 0.5, height: 12),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    card(width: 50, height: 20, borderRadius: 8),
                    circle(size: 32),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Full section skeleton with header
  static Widget section({
    required String title,
    required int itemCount,
    Widget Function(int index)? itemBuilder,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              circle(size: 24),
              const SizedBox(width: 8),
              line(widthFraction: 0.3, height: 18),
            ],
          ),
          const SizedBox(height: 16),
          ...List.generate(
            itemCount,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: itemBuilder?.call(index) ??
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _highlightColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        line(widthFraction: 0.6, height: 14),
                        const SizedBox(height: 8),
                        line(widthFraction: 0.4, height: 12),
                      ],
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable empty state widget
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 80,
              color: Colors.brown[300],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Responsive breakpoint helper
class Breakpoints {
  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 600;

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= 600 && width < 1024;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= 1024;

  static int getGridColumns(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= 1200) return 3;
    if (width >= 800) return 2;
    return 1;
  }
}
