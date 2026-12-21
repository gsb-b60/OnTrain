import 'package:flutter/material.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/headerBar.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/feature/auth/signUpScreen.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:provider/provider.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  bool isHidden = true;
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  void signIn() async {
    final authController = context.read<AuthController>();
    final result = await authController.signIn(
      emailController.text,
      passwordController.text,
    );
    if (!mounted) {
      return;
    }

    if (result.isError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authController.error ??
                result.error?.message ??
                context.l10n.signInFailed,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.signInSuccess)));
    }
  }

  Future<void> signInWithGoogle() async {
    final authController = context.read<AuthController>();
    final result = await authController.signInWithGoogle();
    if (!mounted || result.isSuccess) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          authController.error ??
              result.error?.message ??
              context.l10n.signInGoogleFailed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final l10n = context.l10n;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            HeaderBar(title: l10n.signInTitle, enableBackButton: false),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.max,
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    l10n.signInWelcome,
                    style: TextStyle(
                      fontSize: AppSizes.large,
                      fontWeight: FontWeight.bold,
                      color: AppColors.aquaTeal,
                      height: 3,
                    ),
                    textAlign: TextAlign.left,
                  ),

                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 15,
                            decoration: BoxDecoration(
                              color: AppColors.aquaTeal,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.signInEmailLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              color: AppColors.aquaTeal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: emailController,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: l10n.signInEmailHint,
                          hintStyle: TextStyle(color: AppColors.aquaTeal),
                          fillColor: AppColors.greyAqua,
                          filled: true,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 15,
                            decoration: BoxDecoration(
                              color: AppColors.aquaTeal,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.commonPasswordLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              color: AppColors.aquaTeal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: passwordController,
                        obscureText: isHidden,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: l10n.commonPasswordHint,
                          fillColor: AppColors.greyAqua,
                          hintStyle: TextStyle(color: AppColors.aquaTeal),
                          filled: true,
                          suffixIcon: GestureDetector(
                            onTapDown: (_) {
                              setState(() {
                                isHidden = !isHidden;
                              });
                            },
                            child: Icon(Icons.visibility),
                          ),
                        ),
                      ),
                    ],
                  ),

                  Column(
                    children: [
                      Container(
                        margin: EdgeInsets.symmetric(
                          vertical: 30.0,
                          horizontal: 30,
                        ),
                        height: 50,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: AppGradients.focus,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: ElevatedButton(
                          onPressed: () {
                            if (auth.state != ViewState.loading &&
                                !auth.googleSignInLoading) {
                              signIn();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: auth.state == ViewState.loading
                                ? const SizedBox(
                                    key: ValueKey('loading'),
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppColors.light,
                                    ),
                                  )
                                : Text(
                                    l10n.signInTitle,
                                    key: const ValueKey('signin'),
                                    style: TextStyle(
                                      fontSize: AppSizes.medium,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.light,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          const Expanded(
                            child: Divider(color: AppColors.gray300),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              l10n.signInOrWith,
                              style: const TextStyle(
                                color: AppColors.gray600,
                                fontSize: AppSizes.small,
                              ),
                            ),
                          ),
                          const Expanded(
                            child: Divider(color: AppColors.gray300),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 30),
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: OutlinedButton.icon(
                            key: const ValueKey('google-sign-in'),
                            onPressed:
                                auth.googleSignInLoading ||
                                    auth.state == ViewState.loading
                                ? null
                                : () {
                                    signInWithGoogle();
                                  },
                            icon: auth.googleSignInLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppColors.aquaTeal,
                                    ),
                                  )
                                : const Icon(
                                    Icons.g_mobiledata_rounded,
                                    size: 28,
                                  ),
                            label: Text(
                              l10n.signInWithGoogle,
                              style: const TextStyle(
                                fontSize: AppSizes.regular,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.aquaTeal,
                              backgroundColor: AppColors.light,
                              side: const BorderSide(color: AppColors.aquaTeal),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        // Text.rich inherits the theme's font and text
                        // scaling; RichText does neither.
                        child: Text.rich(
                          TextSpan(
                            text: l10n.signInNoAccount,
                            style: TextStyle(color: AppColors.black),
                            children: [
                              TextSpan(
                                text: l10n.signInSignUpLink,
                                style: TextStyle(
                                  color: AppColors.aquaTeal,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        onTap: () => {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SignupScreen(),
                            ),
                          ),
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
