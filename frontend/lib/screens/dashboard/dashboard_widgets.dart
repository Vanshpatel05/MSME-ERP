import 'package:flutter/material.dart';

class KpiCard extends StatelessWidget {
	final String title;
	final String value;
	final IconData icon;

	const KpiCard({
		super.key,
		required this.title,
		required this.value,
		required this.icon,
	});

	@override
	Widget build(BuildContext context) {
		return Container(
			padding: const EdgeInsets.all(18),
			decoration: BoxDecoration(
				color: Colors.white,
				borderRadius: BorderRadius.circular(14),
				border: Border.all(color: const Color(0xFFE2E6ED)),
			),
			child: Row(
				children: [
					Icon(icon, color: const Color(0xFF0F4C81), size: 28),
					const SizedBox(width: 14),
					Column(
						crossAxisAlignment: CrossAxisAlignment.start,
						children: [
							Text(title, style: TextStyle(color: Colors.grey.shade600)),
							const SizedBox(height: 4),
							Text(
								value,
								style: const TextStyle(
									fontSize: 22,
									fontWeight: FontWeight.w700,
								),
							),
						],
					),
				],
			),
		);
	}
}

class QuickActions extends StatelessWidget {
	const QuickActions({super.key});

	@override
	Widget build(BuildContext context) {
		return Wrap(
			spacing: 12,
			runSpacing: 12,
			children: const [
				_ActionButton(icon: Icons.add_shopping_cart_rounded, label: 'New Sale'),
				_ActionButton(icon: Icons.person_add_rounded, label: 'Add Customer'),
				_ActionButton(icon: Icons.inventory_rounded, label: 'Stock Receipt'),
			],
		);
	}
}

class _ActionButton extends StatelessWidget {
	final IconData icon;
	final String label;

	const _ActionButton({required this.icon, required this.label});

	@override
	Widget build(BuildContext context) {
		return OutlinedButton.icon(
			onPressed: () {},
			icon: Icon(icon),
			label: Text(label),
		);
	}
}

class BusinessOverview extends StatelessWidget {
	const BusinessOverview({super.key});

	@override
	Widget build(BuildContext context) {
		return _Panel(
			title: 'Business Overview',
			child: SizedBox(
				height: 180,
				child: Center(
					child: Text(
						'Sales and collection trends will appear here.',
						style: TextStyle(color: Colors.grey.shade600),
					),
				),
			),
		);
	}
}

class RecentActivity extends StatelessWidget {
	const RecentActivity({super.key});

	@override
	Widget build(BuildContext context) {
		return _Panel(
			title: 'Recent Activity',
			child: Column(
				children: const [
					ListTile(
						contentPadding: EdgeInsets.zero,
						leading: Icon(Icons.info_outline_rounded),
						title: Text('No recent activity'),
					),
				],
			),
		);
	}
}

class _Panel extends StatelessWidget {
	final String title;
	final Widget child;

	const _Panel({required this.title, required this.child});

	@override
	Widget build(BuildContext context) {
		return Container(
			padding: const EdgeInsets.all(20),
			decoration: BoxDecoration(
				color: Colors.white,
				borderRadius: BorderRadius.circular(14),
				border: Border.all(color: const Color(0xFFE2E6ED)),
			),
			child: Column(
				crossAxisAlignment: CrossAxisAlignment.start,
				children: [
					Text(
						title,
						style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
					),
					const SizedBox(height: 14),
					child,
				],
			),
		);
	}
}
