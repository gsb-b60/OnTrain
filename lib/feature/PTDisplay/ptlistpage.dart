import 'package:flutter/material.dart';
import 'package:ontrain/L10n/filter_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/glass.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/pt_filter.dart';
import 'package:ontrain/feature/book/filterpage.dart';
import 'package:ontrain/feature/book/ptcvpage.dart';
import 'package:ontrain/feature/specialties/specialty_catalog.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:provider/provider.dart';

class PTListpage extends StatefulWidget {
  const PTListpage({super.key, this.initialSpecialty, this.isSubPage = false});

  /// When set (e.g. tapped from the Specialties screen), the PT list is
  /// pre-filtered to this specialty on load.
  final String? initialSpecialty;

  /// Shows a back button when the page was opened as a separate sub-page.
  final bool isSubPage;

  @override
  State<PTListpage> createState() => _PTListpageState();
}

class _PTListpageState extends State<PTListpage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = context.read<PTController>();
      controller.getPTs();
      if (widget.initialSpecialty != null) {
        controller.filterBySpecialty(widget.initialSpecialty);
      }
    });
  }

  Future<void> _openFilters() async {
    final controller = context.read<PTController>();
    final result = await Navigator.push<PTFilter>(
      context,
      MaterialPageRoute(
        builder: (context) => Filterpage(initialFilter: controller.filter),
      ),
    );
    if (result != null) {
      controller.applyFilter(result);
    }
  }

  Future<void> _toggleFavorite(String ptId) async {
    final controller = context.read<PTController>();
    await controller.toggleFavorite(ptId);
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
      backgroundColor: AppColors.greyAqua,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlassBackdrop(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = AppLayout.isWide(constraints);
                return Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: wide ? AppLayout.contentMaxWidth : 720,
                    ),
                    child: SizedBox.expand(
                      child: LayoutBuilder(
                        builder: (context, inner) {
                          final horizontal = AppLayout.horizontalPadding(
                            inner.maxWidth,
                          );
                          return Column(
                            children: [
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  horizontal,
                                  12,
                                  horizontal,
                                  0,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SizedBox(
                                      height: 46,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          if (widget.isSubPage)
                                            Align(
                                              alignment: Alignment.centerLeft,
                                              child: GlassIconButton(
                                                icon: Icons
                                                    .arrow_back_ios_new_rounded,
                                                tooltip: l10n.commonBack,
                                                onTap: () {
                                                  Navigator.pop(context);
                                                },
                                              ),
                                            ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 48,
                                            ),
                                            child: Text(
                                              l10n.ptListTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                color: AppColors.gray900,
                                                fontSize: 21,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: 0.2,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: GlassSurface(
                                            borderRadius: 20,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            child: TextField(
                                              onChanged: (value) => context
                                                  .read<PTController>()
                                                  .filterByName(value),
                                              textInputAction:
                                                  TextInputAction.search,
                                              style: const TextStyle(
                                                color: AppColors.gray900,
                                                fontSize: 14.5,
                                              ),
                                              decoration: InputDecoration(
                                                border: InputBorder.none,
                                                isDense: true,
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 14,
                                                    ),
                                                prefixIcon: const Icon(
                                                  Icons.search_rounded,
                                                  color: AppColors.tealDeep,
                                                  size: 20,
                                                ),
                                                prefixIconConstraints:
                                                    const BoxConstraints(
                                                      minWidth: 28,
                                                      minHeight: 20,
                                                    ),
                                                hintText: l10n.ptListSearchHint,
                                                hintStyle: const TextStyle(
                                                  color: AppColors.gray500,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        GlassIconButton(
                                          icon: Icons.tune_rounded,
                                          tooltip: l10n.filtersTooltip,
                                          emphasized: true,
                                          onTap: _openFilters,
                                        ),
                                      ],
                                    ),
                                    // Active specialty chip (from Specialties screen).
                                    Consumer<PTController>(
                                      builder: (context, controller, child) {
                                        final specialty =
                                            controller.currentSpecialty;
                                        if (specialty == null) {
                                          return const SizedBox.shrink();
                                        }
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            top: 12,
                                          ),
                                          child: _ActiveFilterChip(
                                            label: l10n.specialtyChip(
                                              localizedSpecialtyTitle(
                                                l10n,
                                                specialty,
                                              ),
                                            ),
                                            clearTooltip:
                                                l10n.clearSpecialtyTooltip,
                                            onClear: () {
                                              controller.filterBySpecialty(
                                                null,
                                              );
                                            },
                                          ),
                                        );
                                      },
                                    ),
                                    // Active discovery-filter chip (gender / experience / age).
                                    Consumer<PTController>(
                                      builder: (context, controller, child) {
                                        final filter = controller.filter;
                                        if (!filter.isActive) {
                                          return const SizedBox.shrink();
                                        }
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            top: 12,
                                          ),
                                          child: _ActiveFilterChip(
                                            label: filter.localizedSummary(
                                              l10n,
                                            ),
                                            leadingIcon: Icons.filter_alt,
                                            clearTooltip:
                                                l10n.clearFiltersTooltip,
                                            onClear:
                                                controller.clearAdvancedFilter,
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Consumer<PTController>(
                                  builder: (context, ptController, child) {
                                    if (ptController.isLoading &&
                                        ptController.pts.isEmpty) {
                                      return const Center(
                                        child: CircularProgressIndicator(
                                          color: AppColors.tealDeep,
                                        ),
                                      );
                                    }
                                    if (ptController.state == ViewState.error) {
                                      return _PTListError(
                                        message: ptController.error,
                                        onRetry: ptController.refreshPTs,
                                      );
                                    }
                                    if (ptController.pts.isEmpty) {
                                      return _EmptyPTList(
                                        hasFilters:
                                            ptController.hasActiveFilters,
                                        onClearFilters:
                                            ptController.clearFilter,
                                      );
                                    }
                                    return Column(
                                      children: [
                                        Expanded(
                                          child: _buildPTList(
                                            context,
                                            ptController,
                                            wide: wide,
                                            horizontal: horizontal,
                                          ),
                                        ),
                                        _PTPaginationControls(
                                          controller: ptController,
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPTList(
    BuildContext context,
    PTController ptController, {
    required bool wide,
    required double horizontal,
  }) {
    Widget cardAt(int index) {
      final pt = ptController.pts[index];
      return Selector<PTController, bool>(
        selector: (context, controller) => controller.isFavorite(pt.id),
        builder: (context, isFavorite, child) {
          return _PTCard(
            pt: pt,
            isFavorite: isFavorite,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => PTCVPage(pt: pt)),
            ),
            onToggleFavorite: () => _toggleFavorite(pt.id),
          );
        },
      );
    }

    if (wide) {
      // Laptop layout: cards flow into two or three columns.
      return GridView.builder(
        padding: EdgeInsets.fromLTRB(horizontal, 14, horizontal, 8),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 560,
          mainAxisExtent: 92,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: ptController.pts.length,
        itemBuilder: (context, index) => cardAt(index),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(horizontal, 14, horizontal, 8),
      itemCount: ptController.pts.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) => cardAt(index),
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  const _ActiveFilterChip({
    required this.label,
    required this.clearTooltip,
    required this.onClear,
    this.leadingIcon,
  });

  final String label;
  final String clearTooltip;
  final VoidCallback onClear;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: GlassSurface(
        borderRadius: 999,
        padding: const EdgeInsets.only(left: 12, right: 2, top: 2, bottom: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(leadingIcon, size: 16, color: AppColors.tealDeep),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.tealDeep,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
            IconButton(
              onPressed: onClear,
              icon: const Icon(
                Icons.close,
                size: 17,
                color: AppColors.tealDeep,
              ),
              tooltip: clearTooltip,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            ),
          ],
        ),
      ),
    );
  }
}

class _PTCard extends StatelessWidget {
  const _PTCard({
    required this.pt,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final PT pt;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  String get _initial {
    final name = pt.name.trim();
    if (name.isEmpty) return '?';
    return name.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final headline = pt.headline.trim();
    final phone = pt.phoneNumber?.trim() ?? '';
    return GlassSurface(
      borderRadius: 22,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          splashColor: AppColors.aquaTeal.withValues(alpha: 0.10),
          highlightColor: AppColors.aquaTeal.withValues(alpha: 0.05),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppGradients.brand,
                    border: Border.all(
                      color: AppColors.light.withValues(alpha: 0.85),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.aquaTeal.withValues(alpha: 0.28),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Text(
                    _initial,
                    style: const TextStyle(
                      color: AppColors.light,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        pt.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.gray900,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (headline.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          headline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.gray600,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 13,
                              color: AppColors.tealDeep,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                phone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.gray600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onToggleFavorite,
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite
                            ? AppColors.aquaTeal
                            : AppColors.gray600,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PTPaginationControls extends StatelessWidget {
  const _PTPaginationControls({required this.controller});

  final PTController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Center(
        child: GlassSurface(
          borderRadius: 999,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed:
                    controller.hasPreviousPage && !controller.isLoadingMore
                    ? controller.loadPreviousPage
                    : null,
                icon: const Icon(Icons.chevron_left),
                tooltip: l10n.paginationPrevious,
                color: AppColors.tealDeep,
                disabledColor: AppColors.gray400,
              ),
              Text(
                l10n.paginationPage('${controller.currentPage + 1}'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.gray800,
                  fontSize: 13,
                ),
              ),
              IconButton(
                onPressed: controller.hasMore && !controller.isLoadingMore
                    ? controller.loadNextPage
                    : null,
                icon: const Icon(Icons.chevron_right),
                tooltip: l10n.paginationNext,
                color: AppColors.tealDeep,
                disabledColor: AppColors.gray400,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when the repository could not load trainers (network, RLS or server
/// error), so a failed request is not mistaken for an empty directory.
class _PTListError extends StatelessWidget {
  const _PTListError({required this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: GlassSurface(
            borderRadius: 28,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 64, color: AppColors.gray400),
                const SizedBox(height: 12),
                Text(
                  l10n.ptListErrorTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.gray800,
                    fontSize: AppSizes.regular,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message ?? l10n.ptListErrorFallback,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.gray600),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(l10n.ptListTryAgain),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.tealDeep,
                    foregroundColor: AppColors.light,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown when the search / specialty / discovery filters exclude everyone.
class _EmptyPTList extends StatelessWidget {
  const _EmptyPTList({required this.hasFilters, required this.onClearFilters});

  final bool hasFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: GlassSurface(
            borderRadius: 28,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  hasFilters ? Icons.person_search : Icons.groups_outlined,
                  size: 64,
                  color: AppColors.gray400,
                ),
                const SizedBox(height: 12),
                Text(
                  hasFilters ? l10n.ptListEmptyFiltered : l10n.ptListEmpty,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.gray800,
                    fontSize: AppSizes.regular,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (hasFilters) ...[
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: onClearFilters,
                    icon: const Icon(Icons.filter_alt_off, size: 18),
                    label: Text(l10n.clearFilters),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.tealDeep,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
