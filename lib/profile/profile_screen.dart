import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/auth/auth_session.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/validators.dart';
import '../core/widgets/app_snack_bar.dart';
import '../core/widgets/app_success_banner.dart';
import '../core/widgets/auth_card.dart';
import '../core/widgets/auth_text_field.dart';
import '../core/widgets/user_avatar.dart';
import '../settings/settings_screen.dart';
import 'profile_provider.dart';

class _PhotoSelection {
  const _PhotoSelection({this.photo, this.remove = false});

  final Uint8List? photo;
  final bool remove;
}

/// The Profile tab: change photo and name, open Settings, log out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _picker = ImagePicker();

  Uint8List? _pendingPhoto; // chosen but not saved yet
  bool _removePhoto = false;
  bool _showSavedBanner = false;

  void _showMessage(
    String text, {
    AppSnackBarType type = AppSnackBarType.info,
  }) {
    showAppSnackBar(
      messenger: ScaffoldMessenger.of(context),
      colors: context.colors,
      message: text,
      type: type,
    );
  }

  Future<void> _choosePhoto() async {
    final current = context.read<ProfileProvider>().photoBytes;
    final hasPhoto =
        !_removePhoto && (_pendingPhoto != null || current != null);
    final selection = await showDialog<_PhotoSelection>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => _ProfilePhotoDialog(
        picker: _picker,
        initialPhoto: _removePhoto ? null : (_pendingPhoto ?? current),
        hasPhoto: hasPhoto,
      ),
    );

    if (selection == null) return;
    setState(() {
      _pendingPhoto = selection.photo;
      _removePhoto = selection.remove;
      _showSavedBanner = false;
    });
  }

  Future<void> _editProfile(ProfileProvider profile) async {
    final nameController = TextEditingController(text: profile.fullName);
    final mobileController = TextEditingController(text: profile.mobileNumber);
    final addressController = TextEditingController(text: profile.address);
    final formKey = GlobalKey<FormState>();
    var isSaving = false;
    String? errorMessage;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit personal information'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AuthTextField(
                    label: 'Full name',
                    controller: nameController,
                    keyboardType: TextInputType.name,
                    validator: Validators.fullName,
                  ),
                  const SizedBox(height: 12),
                  AuthTextField(
                    label: 'Mobile number',
                    controller: mobileController,
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      final phone = value?.trim() ?? '';
                      if (phone.isEmpty) {
                        return 'Please enter your mobile number';
                      }
                      if (!RegExp(r'^\+?[0-9\s()-]{7,20}$').hasMatch(phone)) {
                        return 'Please enter a valid mobile number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  AuthTextField(
                    label: 'Address',
                    controller: addressController,
                    keyboardType: TextInputType.streetAddress,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Please enter your address'
                        : null,
                  ),
                  if (errorMessage != null)
                    AuthErrorMessage(message: errorMessage!),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving
                  ? null
                  : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() {
                        isSaving = true;
                        errorMessage = null;
                      });
                      final saved = await profile.saveProfile(
                        fullName: nameController.text,
                        mobileNumber: mobileController.text,
                        address: addressController.text,
                      );
                      if (!dialogContext.mounted) return;
                      if (saved) {
                        Navigator.of(dialogContext).pop(true);
                      } else {
                        setDialogState(() {
                          isSaving = false;
                          errorMessage =
                              profile.errorMessage ??
                              'Could not save your profile.';
                        });
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    mobileController.dispose();
    addressController.dispose();
    if (saved == true && mounted) {
      setState(() => _showSavedBanner = true);
    }
  }

  Future<void> _savePhoto(ProfileProvider profile) async {
    final ok = await profile.saveProfile(
      fullName: profile.fullName,
      mobileNumber: profile.mobileNumber,
      address: profile.address,
      newPhoto: _pendingPhoto,
      removePhoto: _removePhoto,
    );
    if (!mounted) return;

    if (ok) {
      setState(() {
        _pendingPhoto = null;
        _removePhoto = false;
        _showSavedBanner = true;
      });
    } else {
      _showMessage(
        profile.errorMessage ?? 'Could not save your profile.',
        type: AppSnackBarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();
    final c = context.colors;

    // Show the new photo right away, before it is saved.
    final Uint8List? shownPhoto = _removePhoto
        ? null
        : (_pendingPhoto ?? profile.photoBytes);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Profile',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
              ),
              IconButton(
                tooltip: 'Settings',
                icon: Icon(Icons.settings_outlined, color: c.primary),
                style: IconButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  backgroundColor: c.card,
                  side: BorderSide(color: c.line),
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_showSavedBanner && profile.errorMessage == null)
            const AppSuccessBanner(message: 'Profile updated successfully'),

          // Photo with the camera button
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                UserAvatar(size: 124, photo: shownPhoto),
                Positioned(
                  right: -6,
                  bottom: -4,
                  child: IconButton.filled(
                    tooltip: 'Change profile photo',
                    icon: const Icon(Icons.photo_camera_outlined, size: 20),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      backgroundColor: c.primary,
                      foregroundColor: c.onPrimary,
                      side: BorderSide(color: c.background, width: 3),
                    ),
                    onPressed: _choosePhoto,
                  ),
                ),
              ],
            ),
          ),
          Center(
            child: TextButton(
              onPressed: _choosePhoto,
              child: const Text('Change photo'),
            ),
          ),
          const SizedBox(height: 8),

          AuthCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Personal information',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _ProfileInfoRow(
                  label: 'Full name',
                  value: profile.fullName,
                  trailing: IconButton(
                    tooltip: 'Edit personal information',
                    icon: Icon(Icons.edit_outlined, color: c.primary, size: 20),
                    onPressed: () => _editProfile(profile),
                  ),
                ),
                _ProfileInfoRow(label: 'Birthdate', value: profile.birthdate),
                _ProfileInfoRow(label: 'Gender', value: profile.gender),
                _ProfileInfoRow(label: 'Email', value: profile.email),
                _ProfileInfoRow(
                  label: 'Mobile number',
                  value: profile.mobileNumber,
                ),
                _ProfileInfoRow(
                  label: 'Address',
                  value: profile.address,
                  showDivider: false,
                ),
              ],
            ),
          ),
          if (_pendingPhoto != null || _removePhoto) ...[
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: profile.isSaving ? null : () => _savePhoto(profile),
              child: const Text('Save changes'),
            ),
          ],
          if (profile.errorMessage != null)
            AuthErrorMessage(message: profile.errorMessage!),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => context.read<AuthSession>().signOut(),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({
    required this.label,
    required this.value,
    this.trailing,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final Widget? trailing;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: c.line)),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: c.muted)),
                const SizedBox(height: 2),
                Text(value.isEmpty ? 'Not provided' : value),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _ProfilePhotoDialog extends StatefulWidget {
  const _ProfilePhotoDialog({
    required this.picker,
    required this.initialPhoto,
    required this.hasPhoto,
  });

  final ImagePicker picker;
  final Uint8List? initialPhoto;
  final bool hasPhoto;

  @override
  State<_ProfilePhotoDialog> createState() => _ProfilePhotoDialogState();
}

class _ProfilePhotoDialogState extends State<_ProfilePhotoDialog> {
  late Uint8List? _preview = widget.initialPhoto;
  bool _removed = false;

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await widget.picker.pickImage(
        source: source,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 70,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _preview = bytes;
        _removed = false;
      });
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(
        messenger: ScaffoldMessenger.of(context),
        colors: context.colors,
        message: 'Could not open the photo. Try again.',
        type: AppSnackBarType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Change profile photo',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              UserAvatar(size: 124, photo: _removed ? null : _preview),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Choose from gallery'),
                ),
              ),
              if (!kIsWeb) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _pick(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Take a photo'),
                  ),
                ),
              ],
              if (widget.hasPhoto && !_removed) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _preview = null;
                      _removed = true;
                    }),
                    style: OutlinedButton.styleFrom(foregroundColor: c.error),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remove photo'),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(
                        context,
                        _PhotoSelection(
                          photo: _removed ? null : _preview,
                          remove: _removed,
                        ),
                      ),
                      child: const Text('Use photo'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
