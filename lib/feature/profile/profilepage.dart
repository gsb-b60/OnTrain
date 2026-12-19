import 'package:flutter/material.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/feature/PTDisplay/favorites_page.dart';
import 'package:ontrain/feature/PTDisplay/pt_earnings_page.dart';
import 'package:ontrain/feature/auth/authGate.dart';
import 'package:ontrain/feature/profile/updateprofilepage.dart';
import 'package:provider/provider.dart';

class ProfilePage extends StatelessWidget {
  final bool isMainScreen;
  const ProfilePage({super.key, required this.isMainScreen});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthController>().user;
    final fullName = user?.fullName.trim() ?? '';
    final displayName = fullName.isEmpty ? l10n.profileUnknownUser : fullName;
    final phone = user?.phone?.trim() ?? '';
    final displayPhone = phone.isEmpty ? l10n.profilePhoneNotSet : phone;
    final displayEmail = user?.email ?? '';
    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            height: 200,
            decoration: BoxDecoration(color: AppColors.aquaTeal),
            child: Column(
              children: [
                Stack(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 70,
                      child: Center(
                        child: Text(
                          l10n.profileTitle,
                          style: TextStyle(
                            fontSize: AppSizes.medium,
                            fontWeight: FontWeight.bold,
                            color: AppColors.light,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  width: 350,
                  height: 100,
                  decoration: BoxDecoration(),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            backgroundImage: AssetImage(
                              "assets/PXL_20251014_011048644~2.jpg",
                            ),
                            radius: 62,
                          ),
                          Positioned.fill(
                            child: Align(
                              alignment: Alignment.bottomRight,
                              child: IconButton.filled(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ProfileUpdatePage(),
                                    ),
                                  );
                                },
                                tooltip: l10n.profileEditTooltip,
                                icon: Icon(Icons.edit_outlined),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.light,
                                fontSize: AppSizes.small,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              displayPhone,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: AppColors.light),
                            ),
                            Text(
                              displayEmail,
                              maxLines: 1,
                              style: TextStyle(color: AppColors.light),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                SizedBox(height: 30),
                SettingButton(
                  ico: Icons.person,
                  title: l10n.profileTitle,
                  onCall: () => {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProfileUpdatePage(),
                      ),
                    ),
                  },
                ),
                Consumer<AuthController>(
                  builder: (context, authController, child) {
                    if (authController.user?.role != UserRole.pt) {
                      return const SizedBox.shrink();
                    }
                    return SettingButton(
                      ico: Icons.account_balance_wallet,
                      title: l10n.profileMyEarnings,
                      onCall: () => {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PTEarningsPage(),
                          ),
                        ),
                      },
                    );
                  },
                ),
                SettingButton(
                  ico: Icons.favorite,
                  title: l10n.profileFavorite,
                  onCall: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const FavoritesPage(),
                      ),
                    );
                  },
                ),
                SettingButton(
                  ico: Icons.payment,
                  title: l10n.profilePayment,
                  onCall: () => {},
                ),
                SettingButton(
                  ico: Icons.privacy_tip,
                  title: l10n.profilePrivate,
                  onCall: () => {},
                ),
                SettingButton(
                  ico: Icons.settings,
                  title: l10n.profileSettings,
                  onCall: () => {},
                ),
                SettingButton(
                  ico: Icons.question_mark,
                  title: l10n.profileHelps,
                  onCall: () => {},
                ),
                SettingButton(
                  ico: Icons.logout,
                  title: l10n.profileLogOut,
                  onCall: () => {
                    context.read<AuthController>().signOut(),
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => AuthGateWay()),
                      (route) => false,
                    ),
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SettingButton extends StatelessWidget {
  final IconData ico;
  final String title;
  final VoidCallback onCall;
  const SettingButton({
    super.key,
    required this.ico,
    required this.title,
    required this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onCall,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 10),
        width: double.infinity,
        child: Row(
          children: [
            Container(
              height: 45,
              width: 75,
              decoration: BoxDecoration(
                color: AppColors.aquaTeal,
                shape: BoxShape.circle,
              ),
              child: Icon(ico, color: AppColors.light),
            ),
            Text(title, style: TextStyle(fontSize: AppSizes.small)),
            Spacer(),
            Icon(Icons.arrow_forward_ios, color: AppColors.aquaTeal),
          ],
        ),
      ),
    );
  }
}
