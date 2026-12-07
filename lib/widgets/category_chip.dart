import 'package:cached_network_image/cached_network_image.dart';
import 'package:cook_book/core/models/category.dart';
import 'package:flutter/material.dart';

import '../core/constants.dart';

/// One category in the horizontal Home list: round image + name.
/// The selected category is highlighted in CookBook orange.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  final Category category;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: isSelected
                ? AppColors.primary
                // ignore: deprecated_member_use
                : AppColors.primary..withValues(alpha: 0.15),
            child: CircleAvatar(
              radius: 29,
              backgroundColor: AppColors.card,
              backgroundImage: CachedNetworkImageProvider(
                category.thumbnail,
              ),
              onBackgroundImageError: (_, __) {},
            ),
          ),
          const SizedBox(height: 6),
          Text(
            category.name,
            style: TextStyle(
              fontWeight:
                  isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? AppColors.primary : AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}
