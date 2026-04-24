import 'package:flutter/material.dart';

import '../../data/models/tag_model.dart';

class TagChip extends StatelessWidget {
  const TagChip({super.key, required this.tag, this.selected = false, this.onTap});

  final TagModel tag;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = tag.color;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? c.withAlpha(56) : c.withAlpha(31),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: c.withAlpha(128)),
        ),
        child: Text(
          tag.label,
          style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
    );
  }
}

