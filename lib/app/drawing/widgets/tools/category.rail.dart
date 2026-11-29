import 'package:flutter/material.dart';
import 'package:kids_drawing_flutter/types/brush.type.dart';
import 'package:kids_drawing_flutter/types/category.model.dart';
import 'package:kids_drawing_flutter/core/ui/button/rounded.button.dart';

/// Category buttons that scroll, with the eraser pinned below them.
class CategoryRail extends StatelessWidget {
  final double gap;
  final double buttonSize;
  final double imageSize;
  final double verticalPadding;
  final double horizontalPadding;
  final String selectedCategory;
  final List<CategoryModel> categories;
  final ValueChanged<String> onCategoryTap;

  const CategoryRail({
    super.key,
    required this.gap,
    required this.buttonSize,
    required this.imageSize,
    required this.categories,
    required this.verticalPadding,
    required this.onCategoryTap,
    required this.horizontalPadding,
    required this.selectedCategory,
  });

  static bool _isEraser(CategoryModel category) {
    return category.brushType == BrushType.eraser;
  }

  Widget _button(CategoryModel category) {
    return _RailButton(
      category: category,
      size: buttonSize,
      imageSize: imageSize,
      selected: category.name == selectedCategory,
      onTap: onCategoryTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scrolling = categories.where((c) => !_isEraser(c)).toList();
    final pinned = categories.where(_isEraser);

    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            primary: false,
            clipBehavior: Clip.none,
            itemCount: scrolling.length,
            padding: EdgeInsets.only(
              top: verticalPadding,
              bottom: gap,
              left: horizontalPadding,
              right: horizontalPadding,
            ),
            separatorBuilder: (context, index) => SizedBox(height: gap),
            itemBuilder: (context, index) => _button(scrolling[index]),
          ),
        ),
        for (final category in pinned)
          Padding(
            padding: EdgeInsets.only(
              bottom: verticalPadding,
              left: horizontalPadding,
              right: horizontalPadding,
            ),
            child: _button(category),
          ),
      ],
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
    required this.category,
    required this.size,
    required this.imageSize,
    required this.selected,
    required this.onTap,
  });

  final CategoryModel category;
  final double size;
  final double imageSize;
  final bool selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final fill = selected ? category.activeColor : category.mutedColor;
    return Align(
      alignment: Alignment.centerRight,
      child: Transform.scale(
        scale: selected ? 1.08 : 1.0,
        child: RoundedButton(
          size: size,
          imageSize: imageSize,
          backgroundColor: fill,
          onPressed: () => onTap(category.name),
          image: Image.asset(category.image),
        ),
      ),
    );
  }
}
