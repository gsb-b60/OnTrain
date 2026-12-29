import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/enum_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/glass.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/feature/auth/auth_widgets.dart';
import 'package:ontrain/feature/auth/signInScreen.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:provider/provider.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => SignupScreenState();
}

class SignupScreenState extends State<SignupScreen> {
  DateTime selectedDate = DateTime(2000, 10, 15);
  UserRole? selectedRole;
  bool isHidden = true;
  bool _awaitingGoogleSession = false;
  AuthController? _authController;
  final passwordControlller = TextEditingController();
  final emailController = TextEditingController();
  final nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthController>();
      _authController = auth;
      auth.addListener(_handleAuthChanged);
    });
  }

  @override
  void dispose() {
    _authController?.removeListener(_handleAuthChanged);
    passwordControlller.dispose();
    emailController.dispose();
    nameController.dispose();
    super.dispose();
  }

  /// After a Google OAuth launch the real session arrives through the auth
  /// deep link. HomePage loads the profile underneath this route and updates
  /// [AuthController]; once that succeeds, close this screen so the user lands
  /// on the home page instead of staying on the sign-up form.
  void _handleAuthChanged() {
    if (!mounted || !_awaitingGoogleSession) return;
    final auth = _authController;
    if (auth != null && auth.state == ViewState.success && auth.user != null) {
      _finishGoogleSignUp();
    }
  }

  void _finishGoogleSignUp() {
    if (!mounted) return;
    _awaitingGoogleSession = false;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void signUp() async {
    final l10n = context.l10n;
    if (selectedRole == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.signUpMissingInfo)));
      return;
    }
    final authController = context.read<AuthController>();
    if (authController.state == ViewState.loading ||
        authController.googleSignInLoading) {
      return;
    }
    // An abandoned Google attempt must not intercept the email sign-up flow.
    _awaitingGoogleSession = false;
    final result = await authController.signUp(
      emailController.text,
      passwordControlller.text,
      selectedRole!,
      nameController.text,
      selectedDate,
    );
    if (!mounted) {
      return;
    }
    if (result.isSuccess) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.signUpSuccess)));
      Navigator.pop(context);
    } else {
      final error =
          authController.error ??
          result.error?.message ??
          l10n.commonUnknownError;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.signUpFailed(error))));
    }
  }

  Future<void> signUpWithGoogle() async {
    final l10n = context.l10n;
    final authController = context.read<AuthController>();
    if (authController.googleSignInLoading ||
        authController.state == ViewState.loading) {
      return;
    }
    setState(() {
      _awaitingGoogleSession = true;
    });
    final result = await authController.signInWithGoogle();
    if (!mounted) return;
    if (result.isSuccess) {
      if (authController.state == ViewState.success &&
          authController.user != null) {
        _finishGoogleSignUp();
      }
      return;
    }
    setState(() {
      _awaitingGoogleSession = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          authController.error ??
              result.error?.message ??
              l10n.signUpGoogleFailed,
        ),
      ),
    );
  }

  void showCupertinoDatePicker() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          height: 300,
          decoration: BoxDecoration(
            color: AppColors.light.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.light.withValues(alpha: 0.9),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.aquaTeal.withValues(alpha: 0.22),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              children: [
                Container(
                  height: 5,
                  width: 40,
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.gray300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                Expanded(
                  child: CupertinoDatePicker(
                    backgroundColor: Colors.transparent,
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: selectedDate,
                    onDateTimeChanged: (DateTime newDate) {
                      setState(() {
                        selectedDate = newDate;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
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
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AuthHeader(title: l10n.signUpTitle),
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
                                  label: l10n.signUpNameLabel,
                                  hint: l10n.signUpNameHint,
                                  controller: nameController,
                                  prefixIcon: Icons.person_outline_rounded,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.name],
                                ),
                                const SizedBox(height: 16),
                                AuthTextField(
                                  label: l10n.commonPasswordLabel,
                                  hint: l10n.commonPasswordHint,
                                  controller: passwordControlller,
                                  obscureText: isHidden,
                                  prefixIcon: Icons.lock_outline_rounded,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [
                                    AutofillHints.newPassword,
                                  ],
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
                                const SizedBox(height: 16),
                                AuthTextField(
                                  label: l10n.commonEmailLabel,
                                  hint: l10n.signUpEmailHint,
                                  controller: emailController,
                                  prefixIcon: Icons.mail_outline_rounded,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                ),
                                const SizedBox(height: 16),
                                AuthFieldLabel(
                                  label: l10n.commonDateOfBirthLabel,
                                ),
                                const SizedBox(height: 8),
                                _DateOfBirthField(
                                  date: selectedDate,
                                  onTap: showCupertinoDatePicker,
                                ),
                                const SizedBox(height: 16),
                                AuthFieldLabel(
                                  label: l10n.signUpAccountTypeLabel,
                                ),
                                const SizedBox(height: 8),
                                _RoleDropdown(
                                  value: selectedRole,
                                  onChanged: (UserRole? newValue) {
                                    setState(() {
                                      selectedRole = newValue;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          AuthPrimaryButton(
                            label: l10n.signUpButton,
                            loading: auth.state == ViewState.loading,
                            onPressed: () {
                              if (auth.state != ViewState.loading &&
                                  !auth.googleSignInLoading) {
                                signUp();
                              }
                            },
                          ),
                          const SizedBox(height: 18),
                          AuthOrDivider(label: l10n.signUpOrWith),
                          const SizedBox(height: 16),
                          GoogleAuthButton(
                            key: const ValueKey('google-sign-up'),
                            label: l10n.signUpWithGoogle,
                            loading: auth.googleSignInLoading,
                            onPressed: () {
                              if (auth.googleSignInLoading ||
                                  auth.state == ViewState.loading) {
                                return;
                              }
                              signUpWithGoogle();
                            },
                          ),
                          const SizedBox(height: 18),
                          AuthSwitchPrompt(
                            prefix: l10n.signUpHaveAccount,
                            action: l10n.signUpLogInLink,
                            onTap: () {
                              final navigator = Navigator.of(context);
                              if (navigator.canPop()) {
                                navigator.pop();
                              } else {
                                navigator.push(
                                  MaterialPageRoute(
                                    builder: (context) => const SignInScreen(),
                                  ),
                                );
                              }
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

class _DateOfBirthField extends StatelessWidget {
  const _DateOfBirthField({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.light.withValues(alpha: 0.62),
            borderRadius: radius,
            border: Border.all(color: AppColors.light.withValues(alpha: 0.85)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                size: 20,
                color: AppColors.tealDeep,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  DateFormat('dd/MM/yyyy').format(date),
                  style: const TextStyle(
                    color: AppColors.gray900,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(Icons.expand_more_rounded, color: AppColors.gray500),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleDropdown extends StatelessWidget {
  const _RoleDropdown({required this.value, required this.onChanged});

  final UserRole? value;
  final ValueChanged<UserRole?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppColors.light.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.light.withValues(alpha: 0.85)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<UserRole>(
          value: value,
          isExpanded: true,
          borderRadius: BorderRadius.circular(16),
          dropdownColor: AppColors.light,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.tealDeep,
          ),
          hint: Text(
            l10n.signUpSelectRoleHint,
            style: const TextStyle(
              color: AppColors.gray500,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          style: const TextStyle(
            color: AppColors.gray900,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
          items: UserRole.selectableRoles.map((UserRole role) {
            return DropdownMenuItem<UserRole>(
              value: role,
              child: Text(role.label(l10n)),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
