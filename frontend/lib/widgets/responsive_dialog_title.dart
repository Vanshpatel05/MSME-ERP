import 'package:flutter/material.dart';

class ResponsiveDialogTitle extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color iconColor;

  const ResponsiveDialogTitle({
    super.key,
    required this.icon,
    required this.title,
    this.iconColor = Colors.black87,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
