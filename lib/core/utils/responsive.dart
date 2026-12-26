import 'package:material_ui/material_ui.dart';

/// Breakpoints and layout helpers for clean phone, tablet, and desktop layouts.
class Responsive {
  Responsive._();

  static const double mediumBreakpoint = 680;
  static const double expandedBreakpoint = 1040;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < mediumBreakpoint;

  static bool isMedium(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= mediumBreakpoint && w < expandedBreakpoint;
  }

  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= expandedBreakpoint;

  static int gridColumns(double width, {int maxColumns = 3}) {
    if (width >= 1060) return maxColumns;
    if (width >= 660) return maxColumns >= 2 ? 2 : 1;
    return 1;
  }

  static double horizontalPadding(double width) {
    if (width >= 1060) return 28;
    if (width >= 660) return 20;
    return 16;
  }
}

/// Constrains wide layouts cleanly while keeping full width on phones.
class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = 1180,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
  }
}

/// Renders [children] in a responsive grid without nested scrollable overflow.
class ResponsiveCardGrid extends StatelessWidget {
  const ResponsiveCardGrid({
    super.key,
    required this.children,
    required this.columns,
    this.spacing = 12,
    this.runSpacing = 12,
  });

  final List<Widget> children;
  final int columns;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) {
    if (columns <= 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) SizedBox(height: runSpacing),
          ],
        ],
      );
    }

    final rows = <Widget>[];
    for (int i = 0; i < children.length; i += columns) {
      final rowItems = <Widget>[];
      for (int c = 0; c < columns; c++) {
        final idx = i + c;
        rowItems.add(
          Expanded(
            child: idx < children.length
                ? children[idx]
                : const SizedBox.shrink(),
          ),
        );
        if (c < columns - 1) rowItems.add(SizedBox(width: spacing));
      }
      rows.add(
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rowItems,
        ),
      );
      if (i + columns < children.length) {
        rows.add(SizedBox(height: runSpacing));
      }
    }

    return Column(children: rows);
  }
}

/// Places two form fields side-by-side on medium/wide screens and stacks them on small phones.
class ResponsiveFormRow extends StatelessWidget {
  const ResponsiveFormRow({
    super.key,
    required this.first,
    required this.second,
    this.spacing = 12,
    this.breakpoint = 520,
  });

  final Widget first;
  final Widget second;
  final double spacing;
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              SizedBox(width: spacing),
              Expanded(child: second),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            first,
            SizedBox(height: spacing),
            second,
          ],
        );
      },
    );
  }
}
