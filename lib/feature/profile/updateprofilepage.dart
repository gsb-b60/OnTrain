import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/user_avatar.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:provider/provider.dart';

class ProfileUpdatePage extends StatefulWidget {
  const ProfileUpdatePage({super.key});

  @override
  State<ProfileUpdatePage> createState() => _ProfileUpdatePageState();
}

class _ProfileUpdatePageState extends State<ProfileUpdatePage> {
  static const List<String> _genderOptions = [
    'male',
    'female',
    'other',
    'prefer_not_to_say',
  ];
  static const Map<String, String> _mimeByExtension = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
    'gif': 'image/gif',
  };

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  DateTime? _dateOfBirth;
  String? _gender;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthController>().user;
    _fullNameController = TextEditingController(text: user?.fullName ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _dateOfBirth = user?.dateOfBirth;
    _gender = user?.gender;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final initial = _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() => _dateOfBirth = picked);
    }
  }

  String _resolveContentType(XFile file) {
    final mime = file.mimeType;
    if (mime != null && _mimeByExtension.containsValue(mime)) return mime;
    final name = file.name.toLowerCase();
    final dot = name.lastIndexOf('.');
    if (dot != -1) {
      final byExtension = _mimeByExtension[name.substring(dot + 1)];
      if (byExtension != null) return byExtension;
    }
    return 'image/jpeg';
  }

  Future<void> _pickAndUploadAvatar() async {
    final auth = context.read<AuthController>();
    if (auth.avatarUploading) return;

    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.avatarUploadFailed)));
      return;
    }
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    final result = await auth.uploadAvatar(
      bytes: bytes,
      contentType: _resolveContentType(picked),
    );
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.isSuccess
              ? context.l10n.avatarUploaded
              : context.l10n.avatarUploadFailed,
        ),
      ),
    );
  }

  String _genderLabel(BuildContext context, String value) {
    final l10n = context.l10n;
    return switch (value) {
      'male' => l10n.genderMale,
      'female' => l10n.genderFemale,
      'other' => l10n.genderOther,
      _ => l10n.genderPreferNotToSay,
    };
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final auth = context.read<AuthController>();
    final result = await auth.updateProfile(
      fullName: _fullNameController.text,
      phone: _phoneController.text,
      dateOfBirth: _dateOfBirth,
      gender: _gender,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    final messenger = ScaffoldMessenger.of(context);
    if (result.isSuccess) {
      messenger.showSnackBar(
        SnackBar(content: Text(context.l10n.profileSaved)),
      );
      Navigator.of(context).pop(true);
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result.error?.message ?? context.l10n.commonUnknownError,
          ),
        ),
      );
    }
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: AppColors.greyAqua,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.aquaTeal, width: 1.5),
      ),
    );
  }

  Widget _fieldLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.little),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: AppSizes.small,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final auth = context.watch<AuthController>();
    final user = auth.user;
    final dobText = _dateOfBirth == null
        ? l10n.profileDateNotSet
        : MaterialLocalizations.of(context).formatMediumDate(_dateOfBirth!);

    return Scaffold(
      body: Column(
        children: [
          Container(
            height: 200,
            decoration: const BoxDecoration(color: AppColors.aquaTeal),
            child: Column(
              children: [
                Stack(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 65,
                      child: Center(
                        child: Text(
                          l10n.profileEditTitle,
                          style: const TextStyle(
                            fontSize: AppSizes.medium,
                            fontWeight: FontWeight.bold,
                            color: AppColors.light,
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          tooltip: l10n.commonBack,
                          icon: const Icon(
                            Icons.arrow_back_ios,
                            color: AppColors.light,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Stack(
                  children: [
                    UserAvatar(
                      radius: 62,
                      avatarUrl: user?.avatarUrl,
                      gender: _gender ?? user?.gender,
                    ),
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: IconButton.filled(
                          key: const Key('profile-avatar-edit-button'),
                          onPressed: auth.avatarUploading
                              ? null
                              : _pickAndUploadAvatar,
                          tooltip: l10n.profileChangeAvatar,
                          icon: auth.avatarUploading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.light,
                                  ),
                                )
                              : const Icon(Icons.edit),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ResponsiveContent(
              maxWidth: 720,
              fillHeight: true,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  vertical: 30,
                  horizontal: 30,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      _fieldLabel(context, l10n.updateFullName),
                      TextFormField(
                        key: const Key('profile-full-name-field'),
                        controller: _fullNameController,
                        enabled: !_saving,
                        maxLines: 1,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        decoration: _inputDecoration(),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return l10n.profileNameRequired;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSizes.padding),
                      _fieldLabel(context, l10n.updatePhoneNumber),
                      TextFormField(
                        key: const Key('profile-phone-field'),
                        controller: _phoneController,
                        enabled: !_saving,
                        maxLines: 1,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        decoration: _inputDecoration(),
                      ),
                      const SizedBox(height: AppSizes.padding),
                      _fieldLabel(context, l10n.commonEmailLabel),
                      TextFormField(
                        key: const Key('profile-email-field'),
                        controller: _emailController,
                        readOnly: true,
                        maxLines: 1,
                        style: const TextStyle(color: AppColors.gray500),
                        decoration: _inputDecoration(),
                      ),
                      const SizedBox(height: AppSizes.padding),
                      _fieldLabel(context, l10n.commonDateOfBirthLabel),
                      InkWell(
                        key: const Key('profile-dob-field'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: _saving ? null : _pickDate,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 15,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.greyAqua,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  dobText,
                                  style: TextStyle(
                                    color: _dateOfBirth == null
                                        ? AppColors.gray500
                                        : AppColors.black,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.calendar_today_outlined,
                                color: AppColors.aquaTeal,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSizes.padding),
                      _fieldLabel(context, l10n.profileGenderLabel),
                      DropdownButtonFormField<String>(
                        key: const Key('profile-gender-field'),
                        initialValue: _gender,
                        decoration: _inputDecoration(),
                        hint: Text(
                          l10n.profileGenderUnset,
                          style: const TextStyle(color: AppColors.gray500),
                        ),
                        items: [
                          for (final option in _genderOptions)
                            DropdownMenuItem(
                              value: option,
                              child: Text(_genderLabel(context, option)),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() => _gender = value),
                      ),
                      const SizedBox(height: AppSizes.large),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: const Key('profile-save-button'),
                          onPressed: _saving ? null : _save,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.aquaTeal,
                            padding: const EdgeInsets.symmetric(
                              vertical: 15,
                              horizontal: 30,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.light,
                                  ),
                                )
                              : Text(
                                  l10n.profileSave,
                                  style: const TextStyle(
                                    color: AppColors.light,
                                    fontWeight: FontWeight.w500,
                                    fontSize: AppSizes.small,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
