import 'package:flutter/material.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:provider/provider.dart';

class favoriteIconBtn extends StatelessWidget {
  const favoriteIconBtn({super.key, required this.pt});

  final PT pt;

  Future<void> _toggle(BuildContext context) async {
    final controller = context.read<PTController>();
    await controller.toggleFavorite(pt.id);
    if (!context.mounted) return;

    final error = controller.favoriteError;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFavorite = context.select<PTController, bool>(
      (controller) => controller.isFavorite(pt.id),
    );

    return IconButton.filled(
      color: AppColors.aquaTeal,
      style: IconButton.styleFrom(backgroundColor: AppColors.greyAqua),
      iconSize: 16,
      visualDensity: VisualDensity.compact,
      onPressed: () => _toggle(context),
      icon: Icon(isFavorite ? Icons.favorite : Icons.favorite_border),
    );
  }
}
