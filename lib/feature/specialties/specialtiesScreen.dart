import 'package:flutter/material.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/headerBar.dart';
import 'package:ontrain/controller/ptController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/feature/specialties/specialty_catalog.dart';
import 'package:provider/provider.dart';

class SpecialtiesScreen extends StatelessWidget {
  const SpecialtiesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: AppColors.light,
      body: ResponsiveContent(
        maxWidth: 1100,
        fillHeight: true,
        child: Column(
          children: [
            HeaderBar(title: l10n.specialtiesTitle),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 16.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Search Bar
                  TextField(
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: l10n.specialtiesSearchHint,
                      fillColor: AppColors.greyAqua,
                      hintStyle: const TextStyle(color: AppColors.aquaTeal),
                      filled: true,
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.aquaTeal,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 15),
                      enabledBorder: OutlineInputBorder(
                        borderSide: BorderSide.none,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: const BorderSide(
                          color: AppColors.aquaTeal,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.specialtiesBrowse,
                    style: TextStyle(
                      fontSize: AppSizes.medium,
                      fontWeight: FontWeight.bold,
                      color: AppColors.aquaTeal,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final columns = width >= 960 ? 4 : (width >= 640 ? 3 : 2);
                  final aspect = columns >= 4
                      ? 1.3
                      : (columns == 3 ? 1.05 : 0.85);
                  return GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: aspect,
                    ),
                    itemCount: specialtyCatalog.length,
                    itemBuilder: (context, index) {
                      final specialty = specialtyCatalog[index];
                      return GestureDetector(
                        onTap: () {
                          context.read<PTController>().filterBySpecialty(
                            specialty.title,
                          );
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PTListpage(
                                initialSpecialty: specialty.title,
                                isSubPage: true,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.light,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.greyAqua,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.black.withValues(alpha: 0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.greyAqua,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  specialty.icon,
                                  color: AppColors.aquaTeal,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                specialty.localizedTitle(l10n),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppColors.black,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                specialty.localizedDescription(l10n),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            // Primary Action at the bottom
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  height: 50,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: AppGradients.focus,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Center(
                    child: Text(
                      l10n.specialtiesBackHome,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.light,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
