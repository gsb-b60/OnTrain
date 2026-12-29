import 'package:flutter/material.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/feature/book/ptcvpage.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:provider/provider.dart';

/// Lists the signed-in user's favorited trainers, newest favourite first.
///
/// The list is loaded from [PTController.loadFavoritePTs] every time the page
/// opens (and when returning from a trainer profile or the PT list) because
/// favorites can change on those screens. Removing a favorite reuses the
/// optimistic [PTController.toggleFavorite], so the row disappears immediately
/// and comes back with an error snackbar if the write fails.
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PTController>().loadFavoritePTs();
    });
  }

  Future<void> _reload() async {
    await context.read<PTController>().loadFavoritePTs();
  }

  Future<void> _openTrainer(PT pt) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => PTCVPage(pt: pt)),
    );
    if (!mounted) return;
    await _reload();
  }

  Future<void> _browseTrainers() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PTListpage(isSubPage: true),
      ),
    );
    if (!mounted) return;
    await _reload();
  }

  Future<void> _removeFavorite(PT pt) async {
    final controller = context.read<PTController>();
    await controller.toggleFavorite(pt.id);
    if (!mounted) return;

    final error = controller.favoriteError;
    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(color: AppColors.aquaTeal),
            padding: const EdgeInsets.only(bottom: 12),
            child: Stack(
              children: [
                SizedBox(
                  height: 65,
                  width: double.infinity,
                  child: Center(
                    child: Text(
                      l10n.favoritesTitle,
                      style: TextStyle(
                        color: AppColors.light,
                        fontSize: AppSizes.semiLarge,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context),
                      tooltip: l10n.commonBack,
                      icon: Icon(Icons.arrow_back_ios, color: AppColors.light),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ResponsiveContent(
              maxWidth: AppLayout.detailMaxWidth,
              fillHeight: true,
              child: Consumer<PTController>(
                builder: (context, controller, child) {
                  final favorites = controller.favoritePTs
                      .where((pt) => controller.isFavorite(pt.id))
                      .toList();
                  if (controller.favoritesState == ViewState.loading ||
                      controller.favoritesState == ViewState.idle) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.aquaTeal,
                      ),
                    );
                  }
                  if (controller.favoritesState == ViewState.error) {
                    return _FavoritesError(
                      message: controller.favoritesError,
                      onRetry: _reload,
                    );
                  }
                  if (favorites.isEmpty) {
                    return _FavoritesEmpty(onBrowse: _browseTrainers);
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: favorites.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final pt = favorites[index];
                      return _FavoriteTrainerTile(
                        pt: pt,
                        onTap: () => _openTrainer(pt),
                        onRemove: () => _removeFavorite(pt),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteTrainerTile extends StatelessWidget {
  const _FavoriteTrainerTile({
    required this.pt,
    required this.onTap,
    required this.onRemove,
  });

  final PT pt;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final headline = pt.headline.trim();
    final phone = pt.phoneNumber?.trim() ?? '';
    final ratingCount = pt.totalReviews;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 24,
              backgroundColor: AppColors.greyAqua,
              child: Icon(Icons.person, color: AppColors.aquaTeal),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pt.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.aquaTeal,
                      fontWeight: FontWeight.bold,
                      fontSize: AppSizes.medium,
                    ),
                  ),
                  if (headline.isNotEmpty)
                    Text(
                      headline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.gray700),
                    ),
                  if (phone.isNotEmpty)
                    Text(
                      phone,
                      style: const TextStyle(
                        color: AppColors.gray700,
                        fontSize: AppSizes.small,
                      ),
                    ),
                  if (ratingCount > 0)
                    Row(
                      children: [
                        const Icon(
                          Icons.star,
                          size: 14,
                          color: AppColors.aquaTeal,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${pt.avgRating.toStringAsFixed(1)} ($ratingCount)',
                          style: const TextStyle(
                            color: AppColors.gray700,
                            fontSize: AppSizes.small,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            IconButton(
              onPressed: onRemove,
              tooltip: l10n.favoritesRemoveTooltip,
              icon: const Icon(Icons.favorite, color: AppColors.aquaTeal),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoritesEmpty extends StatelessWidget {
  const _FavoritesEmpty({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.favorite_border,
              size: 64,
              color: AppColors.gray400,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.favoritesEmptyTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.gray700,
                fontSize: AppSizes.regular,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.favoritesEmptyBody,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.gray700),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onBrowse,
              icon: const Icon(Icons.search, size: 18),
              label: Text(l10n.favoritesBrowse),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.aquaTeal,
                foregroundColor: AppColors.light,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoritesError extends StatelessWidget {
  const _FavoritesError({required this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 64, color: AppColors.gray400),
            const SizedBox(height: 12),
            Text(
              l10n.favoritesErrorTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.gray700,
                fontSize: AppSizes.regular,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message ?? l10n.favoritesErrorFallback,
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.gray700),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(l10n.favoritesTryAgain),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.aquaTeal,
                foregroundColor: AppColors.light,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
