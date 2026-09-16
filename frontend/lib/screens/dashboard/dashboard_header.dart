import 'package:flutter/material.dart';

class DashboardHeader extends StatelessWidget {
	final String title;
	final bool isMobile;
	final VoidCallback? onMenuPressed;

	const DashboardHeader({
		super.key,
		required this.title,
		required this.isMobile,
		this.onMenuPressed,
	});

	@override
	Widget build(BuildContext context) {
		return Container(
			height: 76,
			padding: const EdgeInsets.symmetric(horizontal: 24),
			color: Colors.white,
			child: Row(
				children: [
					if (isMobile)
						IconButton(
							tooltip: 'Open menu',
							onPressed: onMenuPressed,
							icon: const Icon(Icons.menu_rounded),
						),
					Text(
						title,
						style: const TextStyle(
							fontSize: 22,
							fontWeight: FontWeight.w700,
							color: Color(0xFF172B4D),
						),
					),
					const Spacer(),
					const CircleAvatar(
						backgroundColor: Color(0xFFE6F0F8),
						child: Icon(Icons.person_rounded, color: Color(0xFF0F4C81)),
					),
				],
			),
		);
	}
}
