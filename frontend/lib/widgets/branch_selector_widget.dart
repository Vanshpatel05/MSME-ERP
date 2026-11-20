import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../models/branch_model.dart';
import '../providers/branch_provider.dart';

class BranchSelectorWidget extends StatelessWidget {
  final bool compact;
  final ValueChanged<String?>? onBranchChanged;

  const BranchSelectorWidget({
    super.key,
    this.compact = false,
    this.onBranchChanged,
  });

  @override
  Widget build(BuildContext context) {
    final branchProvider = context.watch<BranchProvider>();
    final branches = branchProvider.branches;
    final selectedId = branchProvider.selectedBranchId;

    final uniqueBranches = <BranchModel>[];
    final seen = <String>{};
    for (final b in branches) {
      if (b.id.isNotEmpty && seen.add(b.id)) {
        uniqueBranches.add(b);
      }
    }

    final effectiveValue = (selectedId != null &&
            selectedId != 'all' &&
            selectedId.isNotEmpty &&
            uniqueBranches.any((b) => b.id == selectedId))
        ? selectedId
        : 'all';

    if (compact) {
      return SizedBox(
        width: 105,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: effectiveValue,
              isDense: true,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down,
                size: 16,
                color: AppColors.primary,
              ),
              items: [
                const DropdownMenuItem(
                  value: 'all',
                  child: Text(
                    'All branches',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
                ...uniqueBranches.map(
                  (b) => DropdownMenuItem(
                    value: b.id,
                    child: Text(
                      b.code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
              onChanged: (val) {
                final newId = (val == 'all') ? null : val;
                branchProvider.selectBranch(newId);
                onBranchChanged?.call(newId);
              },
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: effectiveValue,
          icon: const Icon(Icons.expand_more, color: AppColors.primary),
          items: [
            DropdownMenuItem(
              value: 'all',
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.allBranchesBadge.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.domain,
                      size: 18,
                      color: AppColors.allBranchesBadge,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'All Branches',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        'DCD-01 + DCD-02',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            ...uniqueBranches.map(
              (b) => DropdownMenuItem(
                value: b.id,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color:
                            (b.isDcd01
                                    ? AppColors.dcd01Badge
                                    : AppColors.dcd02Badge)
                                .withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        Icons.location_on,
                        size: 18,
                        color: b.isDcd01
                            ? AppColors.dcd01Badge
                            : AppColors.dcd02Badge,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          b.code,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        Text(
                          b.address ?? b.name,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          onChanged: (val) {
            final newId = (val == 'all') ? null : val;
            branchProvider.selectBranch(newId);
            onBranchChanged?.call(newId);
          },
        ),
      ),
    );
  }
}
