import 'package:flutter/material.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/data/object/pt_filter.dart';
import 'package:ontrain/feature/book/filterpage.dart';
import 'package:ontrain/feature/book/ptcvpage.dart';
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
    return Scaffold(
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(color: AppColors.aquaTeal),
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                Stack(
                  children: [
                    SizedBox(
                      height: 65,
                      child: Center(
                        child: Text(
                          "Personal Trainer",
                          style: TextStyle(
                            color: AppColors.light,
                            fontSize: AppSizes.semiLarge,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    if (widget.isSubPage)
                      Positioned.fill(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            icon: Icon(
                              Icons.arrow_back_ios,
                              color: AppColors.light,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(),
                        margin: EdgeInsets.only(left: 35, right: 8, bottom: 15),
                        child: TextField(
                          onChanged: (value) =>
                              context.read<PTController>().filterByName(value),
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: AppColors.light,
                            hint: Text(
                              "Seach ....",
                              style: TextStyle(
                                color: AppColors.aquaTeal,
                                fontSize: AppSizes.medium,
                              ),
                            ),
                            // icon: Icon(Icons.search)
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 35),
                      child: IconButton.filled(
                        onPressed: _openFilters,
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.light,
                          foregroundColor: AppColors.aquaTeal,
                        ),
                        icon: const Icon(Icons.tune),
                        tooltip: "Filters",
                      ),
                    ),
                  ],
                ),
                // Active specialty chip (shown when arriving from Specialties)
                Consumer<PTController>(
                  builder: (context, controller, child) {
                    final specialty = controller.currentSpecialty;
                    if (specialty == null) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(
                        left: 35,
                        right: 35,
                        bottom: 12,
                      ),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              "Specialty: $specialty",
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.light,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              controller.filterBySpecialty(null);
                            },
                            icon: const Icon(
                              Icons.close,
                              size: 18,
                              color: AppColors.light,
                            ),
                            visualDensity: VisualDensity.compact,
                            tooltip: "Clear specialty filter",
                          ),
                        ],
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
                        left: 35,
                        right: 35,
                        bottom: 12,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.filter_alt,
                            size: 16,
                            color: AppColors.light,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              filter.summary,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.light,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: controller.clearAdvancedFilter,
                            icon: const Icon(
                              Icons.close,
                              size: 18,
                              color: AppColors.light,
                            ),
                            visualDensity: VisualDensity.compact,
                            tooltip: "Clear filters",
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          // Row(
          //   children: [
          //     IconButton.outlined(
          //       icon: Icon(Icons.line_weight),
          //       onPressed: () => {},
          //     ),
          //     IconButton.outlined(
          //       icon: Icon(Icons.line_weight),
          //       onPressed: () => {},
          //     ),
          //     IconButton.outlined(
          //       icon: Icon(Icons.line_weight),
          //       onPressed: () => {},
          //     ),
          //     IconButton.outlined(
          //       icon: Icon(Icons.line_weight),
          //       onPressed: () => {},
          //     ),
          //     IconButton.outlined(
          //       icon: Icon(Icons.line_weight),
          //       onPressed: () => {},
          //     ),
          //   ],
          // ),
          // SizedBox(height: 35),
          // Container(
          //   width: double.infinity,
          //   margin: EdgeInsets.symmetric(horizontal: 35),
          //   child: Column(
          //     children: [
          //       Row(
          //         children: [
          //           Text("Sort By:"),
          //           GestureDetector(
          //             onTap: () {},
          //             child: Container(
          //               margin: EdgeInsets.symmetric(horizontal: 12),
          //               padding: EdgeInsets.all(6),
          //               decoration: BoxDecoration(
          //                 color: AppColors.aquaTeal,
          //                 borderRadius: BorderRadius.circular(16),
          //               ),
          //               child: Text(
          //                 "A - Z",
          //                 style: TextStyle(color: AppColors.light),
          //               ),
          //             ),
          //           ),
          //           GestureDetector(
          //             onTap: () {
          //               Navigator.push(
          //                 context,
          //                 MaterialPageRoute(builder: (context) => Filterpage()),
          //               );
          //             },
          //             child: Container(
          //               padding: EdgeInsets.all(6),
          //               decoration: BoxDecoration(
          //                 border: Border.all(color: AppColors.aquaTeal),
          //                 borderRadius: BorderRadius.circular(16),
          //               ),
          //               child: Text(
          //                 "Filter",
          //                 style: TextStyle(
          //                   color: AppColors.aquaTeal,
          //                   fontWeight: FontWeight.bold,
          //                 ),
          //               ),
          //             ),
          //           ),
          //           Spacer(),
          //           GestureDetector(
          //             onTap: () => {},
          //             child: Text(
          //               "Top Rating",
          //               style: TextStyle(
          //                 color: AppColors.aquaTeal,
          //                 decoration: TextDecoration.underline,
          //               ),
          //             ),
          //           ),
          //         ],
          //       ),
          //       Divider(thickness: 1, color: Colors.grey),
          //     ],
          //   ),
          // ),
          Expanded(
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 5),
              child: Consumer<PTController>(
                builder: (context, ptController, child) {
                  if (ptController.isLoading && ptController.pts.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.aquaTeal,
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
                      hasFilters: ptController.hasActiveFilters,
                      onClearFilters: ptController.clearFilter,
                    );
                  }
                  return Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          itemCount: ptController.pts.length,
                          itemBuilder: (context, index) {
                            return Material(
                              child: InkWell(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        PTCVPage(pt: ptController.pts[index]),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        // Container(
                                        //   padding: EdgeInsets.all(12),
                                        //   child: CircleAvatar(
                                        //     radius: 52,
                                        //     backgroundImage: AssetImage(
                                        //       "assets/PXL_20251014_011048644~2.jpg",
                                        //     ),
                                        //   ),
                                        // ),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              Row(
                                                children: [
                                                  Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        ptController
                                                            .pts[index]
                                                            .name,
                                                        style: TextStyle(
                                                          color: AppColors
                                                              .aquaTeal,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize:
                                                              AppSizes.medium,
                                                        ),
                                                      ),
                                                      Text(
                                                        ptController
                                                                .pts[index]
                                                                .phoneNumber ??
                                                            '',
                                                      ),
                                                    ],
                                                  ),
                                                  Spacer(),

                                                  // Icon(
                                                  //   Icons.schedule,
                                                  //   color: AppColors.aquaTeal,
                                                  // ),
                                                  // Icon(
                                                  //   Icons.question_mark,
                                                  //   color: AppColors.aquaTeal,
                                                  // ),
                                                  Selector<PTController, bool>(
                                                    selector:
                                                        (
                                                          context,
                                                          controller,
                                                        ) => controller
                                                            .isFavorite(
                                                              controller
                                                                  .pts[index]
                                                                  .id,
                                                            ),
                                                    builder:
                                                        (
                                                          context,
                                                          isFavorite,
                                                          child,
                                                        ) {
                                                          return GestureDetector(
                                                            onTap: () =>
                                                                _toggleFavorite(
                                                                  ptController
                                                                      .pts[index]
                                                                      .id,
                                                                ),
                                                            child: Icon(
                                                              isFavorite
                                                                  ? Icons
                                                                        .favorite
                                                                  : Icons
                                                                        .favorite_border,
                                                              color: AppColors
                                                                  .aquaTeal,
                                                            ),
                                                          );
                                                        },
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    Divider(),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      _PTPaginationControls(controller: ptController),
                    ],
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

class _PTPaginationControls extends StatelessWidget {
  const _PTPaginationControls({required this.controller});

  final PTController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: controller.hasPreviousPage && !controller.isLoadingMore
                ? controller.loadPreviousPage
                : null,
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Previous page',
          ),
          Text(
            'Page ${controller.currentPage + 1}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          IconButton(
            onPressed: controller.hasMore && !controller.isLoadingMore
                ? controller.loadNextPage
                : null,
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Next page',
          ),
        ],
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSizes.padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 64, color: AppColors.gray400),
            const SizedBox(height: 12),
            const Text(
              "Couldn't load trainers",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.gray700,
                fontSize: AppSizes.regular,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message ?? 'Check your connection and try again.',
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.gray700),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Try again'),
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

/// Shown when the search / specialty / discovery filters exclude everyone.
class _EmptyPTList extends StatelessWidget {
  const _EmptyPTList({required this.hasFilters, required this.onClearFilters});

  final bool hasFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Center(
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
            hasFilters
                ? 'No trainers match these filters'
                : 'No trainers available yet',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.gray700,
              fontSize: AppSizes.regular,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: onClearFilters,
              icon: const Icon(Icons.filter_alt_off, size: 18),
              label: const Text('Clear filters'),
              style: TextButton.styleFrom(foregroundColor: AppColors.aquaTeal),
            ),
          ],
        ],
      ),
    );
  }
}
