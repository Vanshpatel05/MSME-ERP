import 'package:flutter/material.dart';

class DashboardSidebar extends StatelessWidget {
	final int selectedIndex;
	final bool collapsed;
	final List<String> navigationItems;
	final ValueChanged<int> onItemSelected;
	final VoidCallback? onCollapse;

	const DashboardSidebar({
		super.key,
		required this.selectedIndex,
		required this.collapsed,
		required this.navigationItems,
		required this.onItemSelected,
		this.onCollapse,
	});

	@override
	Widget build(BuildContext context) {
		return Material(
			color: const Color(0xFF0F4C81),
			child: SizedBox(
				width: collapsed ? 76 : 236,
				child: SafeArea(
					child: Column(
						children: [
							Padding(
								padding: const EdgeInsets.all(20),
								child: Row(
									children: [
										const Icon(Icons.storefront_rounded, color: Colors.white),
										if (!collapsed) ...[
											const SizedBox(width: 12),
											const Expanded(
												child: Text(
													  'Dipika Cement Depo',
													style: TextStyle(
														color: Colors.white,
														fontWeight: FontWeight.w700,
													),
												),
											),
										],
									],
								),
							),
							Expanded(
								child: ListView.builder(
									itemCount: navigationItems.length,
									itemBuilder: (context, index) {
										final selected = index == selectedIndex;
										return ListTile(
											selected: selected,
											selectedTileColor: Colors.white.withValues(alpha: 0.14),
											leading: Icon(
												_icons[index % _icons.length],
												color: Colors.white,
											),
											title: collapsed
													? null
													: Text(
															navigationItems[index],
															style: const TextStyle(color: Colors.white),
														),
											onTap: () => onItemSelected(index),
										);
									},
								),
							),
							if (onCollapse != null)
								IconButton(
									tooltip: collapsed ? 'Expand sidebar' : 'Collapse sidebar',
									onPressed: onCollapse,
									icon: Icon(
										collapsed
												? Icons.chevron_right_rounded
												: Icons.chevron_left_rounded,
										color: Colors.white,
									),
								),
						],
					),
				),
			),
		);
	}

	static const _icons = [
		Icons.dashboard_rounded,
		Icons.people_alt_rounded,
		Icons.inventory_2_rounded,
		Icons.point_of_sale_rounded,
		Icons.shopping_cart_rounded,
		Icons.warehouse_rounded,
		Icons.payments_rounded,
		Icons.receipt_long_rounded,
		Icons.engineering_rounded,
		Icons.assignment_return_rounded,
		Icons.bar_chart_rounded,
	];
}
