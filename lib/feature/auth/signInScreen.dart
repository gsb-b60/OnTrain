import 'package:flutter/material.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/glass.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/feature/auth/auth_widgets.dart';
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

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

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
      backgroundColor: AppColors.greyAqua,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlassBackdrop(),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontal = constraints.maxWidth >= 720 ? 32.0 : 20.0;
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    12,
                    horizontal,
                    MediaQuery.paddingOf(context).bottom + 32,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AuthHeader(title: l10n.signInTitle, showBack: false),
                          const SizedBox(height: 18),
                          AuthHero(title: l10n.signInWelcome),
                          const SizedBox(height: 16),
                          GlassSurface(
                            borderRadius: 30,
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AuthTextField(
                                  label: l10n.signInEmailLabel,
                                  hint: l10n.signInEmailHint,
                                  controller: emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  prefixIcon: Icons.mail_outline_rounded,
                                ),
                                const SizedBox(height: 16),
                                AuthTextField(
                                  label: l10n.commonPasswordLabel,
                                  hint: l10n.commonPasswordHint,
                                  controller: passwordController,
                                  obscureText: isHidden,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  prefixIcon: Icons.lock_outline_rounded,
                                  onSubmitted: (_) {
                                    if (auth.state != ViewState.loading &&
                                        !auth.googleSignInLoading) {
                                      signIn();
                                    }
                                  },
                                  suffixIcon: IconButton(
                                    onPressed: () {
                                      setState(() {
                                        isHidden = !isHidden;
                                      });
                                    },
                                    icon: const Icon(
                                      Icons.visibility,
                                      size: 20,
                                      color: AppColors.gray600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          AuthPrimaryButton(
                            label: l10n.signInTitle,
                            loading: auth.state == ViewState.loading,
                            onPressed: () {
                              if (auth.state != ViewState.loading &&
                                  !auth.googleSignInLoading) {
                                signIn();
                              }
                            },
                          ),
                          const SizedBox(height: 18),
                          AuthOrDivider(label: l10n.signInOrWith),
                          const SizedBox(height: 16),
                          GoogleAuthButton(
                            key: const ValueKey('google-sign-in'),
                            label: l10n.signInWithGoogle,
                            loading: auth.googleSignInLoading,
                            onPressed: () {
                              if (auth.googleSignInLoading ||
                                  auth.state == ViewState.loading) {
                                return;
                              }
                              signInWithGoogle();
                            },
                          ),
                          const SizedBox(height: 18),
                          AuthSwitchPrompt(
                            prefix: l10n.signInNoAccount,
                            action: l10n.signInSignUpLink,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const SignupScreen(),
                                ),
                              );
                            },
                          ),
                        ],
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
}
