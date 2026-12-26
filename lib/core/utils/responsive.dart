import 'package:material_ui/material_ui.dart';

/// Mobile-first Android layout helpers.
class Responsive {
  Responsive._();

  static const double horizontalPad = 16;

  /// Places two form fields side-by-side only when there is comfortable phone room.
  static int pairColumns(double width, {double minPairWidth = 440}) =>
      width >= minPairWidth ? 2 : 1;
}

/// Constrains content width cleanly on large phones/landscape WITHOUT ever
/// stretching vertically (heightFactor: 1.0 prevents Scaffold.bottomNavigationBar bugs).
class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = 640,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final inner =
        padding != null ? Padding(padding: padding!, child: child) : child;
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1.0,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: inner,
      ),
    );
  }
}

/// Renders [children] in a 1- or 2-column grid cleanly without nested scrolling.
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
        mainAxisSize: MainAxisSize.min,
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }
}

/// Side-by-side form fields when wide enough (e.g., landscape phone), stacked on portrait phones.
class ResponsiveFormRow extends StatelessWidget {
  const ResponsiveFormRow({
    super.key,
    required this.first,
    required this.second,
    this.spacing = 12,
    this.breakpoint = 460,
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
          mainAxisSize: MainAxisSize.min,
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
