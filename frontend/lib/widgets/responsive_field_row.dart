import 'package:flutter/material.dart';

class ResponsiveFieldRow extends StatelessWidget {
  final List<Widget> fields;
  final List<int>? flexes;
  final double breakpoint;
  final double spacing;

  const ResponsiveFieldRow({
    super.key,
    required this.fields,
    this.flexes,
    this.breakpoint = 520,
    this.spacing = 12,
  }) : assert(flexes == null || flexes.length == fields.length);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth || constraints.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < fields.length; index++) ...[
                if (index > 0) SizedBox(height: spacing),
                fields[index],
              ],
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < fields.length; index++) ...[
              if (index > 0) SizedBox(width: spacing),
              Expanded(flex: flexes?[index] ?? 1, child: fields[index]),
            ],
          ],
        );
      },
    );
  }
}
