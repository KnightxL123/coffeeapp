import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../widgets/app_snackbars.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  String? _photoUrl;
  Uint8List? _photoBytes;
  String? _initialName;
  String? _initialPhone;

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _initialName = user?.displayName ?? 'Coffee Lover';
    _initialPhone = user?.phoneNumber ?? '';
    _photoUrl = user?.photoURL;

    _nameController = TextEditingController(text: _initialName);
    _emailController = TextEditingController(
      text: user?.email ?? 'coffee.lover@example.com',
    );
    _phoneController = TextEditingController(
      text: _initialPhone,
    );

    _loadUserAvatarFromFirestore();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loadUserAvatarFromFirestore() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = doc.data();
      final avatarBase64 = data?['avatarBase64'] as String?;
      if (avatarBase64 == null || avatarBase64.isEmpty) return;

      final bytes = base64Decode(avatarBase64);
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
      });
    } catch (_) {
      // Ignore avatar load errors; keep default avatar.
    }
  }

  bool get _hasProfileChanges {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    return name != (_initialName ?? '') || phone != (_initialPhone ?? '');
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_hasProfileChanges) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.info('No changes to save.'),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final name = _nameController.text.trim();
        final phone = _phoneController.text.trim();
        // Update display name only for now to avoid email re-auth flows.
        await user.updateDisplayName(name);

        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set(
          {
            'name': name,
            'phone': phone,
            'updatedAt': DateTime.now(),
          },
          SetOptions(merge: true),
        );

        _initialName = name;
        _initialPhone = phone;
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.success('Profile updated!'),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('Unable to update profile right now.'),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.brown.shade400),
      ),
      filled: true,
      fillColor: Colors.brown.shade50,
    );
  }

  Future<void> _pickAndUploadPhoto() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('You must be logged in to update your photo.'),
      );
      return;
    }

    final picker = ImagePicker();
    try {
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() {
        _isUploadingPhoto = true;
      });

      final bytes = await picked.readAsBytes();

      final avatarBase64 = base64Encode(bytes);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(
        {'avatarBase64': avatarBase64},
        SetOptions(merge: true),
      );

      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _isUploadingPhoto = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isUploadingPhoto = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('Failed to update profile photo.'),
      );
    }
  }

  Widget _buildProfileAvatar() {
    final hasLocalPhoto = _photoBytes != null;
    final hasRemotePhoto = _photoUrl != null && _photoUrl!.isNotEmpty;

    final avatar = hasLocalPhoto
        ? CircleAvatar(
            key: const ValueKey('localPhoto'),
            radius: 40,
            backgroundColor: Colors.brown.shade100,
            backgroundImage: MemoryImage(_photoBytes!),
          )
        : hasRemotePhoto
            ? CircleAvatar(
                key: const ValueKey('photo'),
                radius: 40,
                backgroundColor: Colors.brown.shade100,
                backgroundImage: NetworkImage(_photoUrl!),
              )
            : CircleAvatar(
                key: const ValueKey('placeholder'),
                radius: 40,
                backgroundColor: Colors.brown.shade100,
                child: Icon(
                  Icons.person,
                  size: 40,
                  color: Colors.brown.shade700,
                ),
              );

    return InkWell(
      onTap: _isUploadingPhoto ? null : _pickAndUploadPhoto,
      borderRadius: BorderRadius.circular(40),
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: avatar,
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: CircleAvatar(
              radius: 14,
              backgroundColor: Colors.brown[400],
              child: _isUploadingPhoto
                  ? const SizedBox(
                      height: 14,
                      width: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Icon(
                      Icons.camera_alt,
                      size: 14,
                      color: Colors.white,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showChangeEmailDialog() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('You must be logged in to change your email.'),
      );
      return;
    }

    final emailController = TextEditingController(
      text: _emailController.text.trim(),
    );
    final passwordController = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();

    final shouldUpdate = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Change email'),
          content: Form(
            key: dialogFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'New email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your new email';
                    }
                    final emailRegex = RegExp(
                      r'^[\w\.-]+@([\w-]+\.)+[\w-]{2,4}$',
                    );
                    if (!emailRegex.hasMatch(value.trim())) {
                      return 'Invalid email format';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (dialogFormKey.currentState?.validate() ?? false) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );

    if (shouldUpdate != true) return;

    final newEmail = emailController.text.trim();
    final password = passwordController.text;

    try {
      final credential = EmailAuthProvider.credential(
        email: user.email ?? '',
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updateEmail(newEmail);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(
        {'email': newEmail},
        SetOptions(merge: true),
      );

      if (!mounted) return;
      setState(() {
        _emailController.text = newEmail;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.success('Email updated successfully.'),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message;
      switch (e.code) {
        case 'invalid-email':
          message = 'The email address is not valid.';
          break;
        case 'email-already-in-use':
          message = 'This email is already in use.';
          break;
        case 'requires-recent-login':
          message = 'Please log in again, then try updating your email.';
          break;
        case 'weak-password':
          message = 'The password is too weak.';
          break;
        case 'wrong-password':
        case 'invalid-credential':
          message = 'The password you entered is incorrect.';
          break;
        default:
          message = 'Failed to update email. Please try again.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error(message),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('Failed to update email. Please try again.'),
      );
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('You must be logged in to change your password.'),
      );
      return;
    }

    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();

    final shouldUpdate = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Change password'),
          content: Form(
            key: dialogFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: newPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a new password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    if (value != newPasswordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (dialogFormKey.currentState?.validate() ?? false) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );

    if (shouldUpdate != true) return;

    final newPassword = newPasswordController.text;

    try {
      await user.updatePassword(newPassword);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.success('Password updated successfully.'),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message;
      switch (e.code) {
        case 'weak-password':
          message = 'The new password is too weak.';
          break;
        case 'requires-recent-login':
          message = 'Please log in again, then try changing your password.';
          break;
        default:
          message = 'Failed to update password. Please try again.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error(message),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('Failed to update password. Please try again.'),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true) {
      await _signOut();
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('You must be logged in to delete your account.'),
      );
      return;
    }

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 28),
              const SizedBox(width: 12),
              const Text('Delete Account?'),
            ],
          ),
          content: const Text(
            'This will permanently delete your account, favorites, reviews, and all associated data.\n\n'
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancel', style: TextStyle(color: Colors.grey.shade700)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete Account'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) return;

    try {
      final uid = user.uid;

      // Delete user's favorites
      final favoritesSnapshot = await FirebaseFirestore.instance
          .collection('favorites')
          .where('userId', isEqualTo: uid)
          .get();
      for (final doc in favoritesSnapshot.docs) {
        await doc.reference.delete();
      }

      // Delete user's reviews
      final reviewsSnapshot = await FirebaseFirestore.instance
          .collection('reviews')
          .where('userId', isEqualTo: uid)
          .get();
      for (final doc in reviewsSnapshot.docs) {
        await doc.reference.delete();
      }

      // Delete user document
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .delete()
          .catchError((_) {});

      // Delete Firebase Auth user
      await user.delete();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.success('Account deleted successfully.'),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      String message;
      if (e.code == 'requires-recent-login') {
        message = 'Please log in again, then try deleting your account.';
      } else {
        message = 'Failed to delete account. Please try again.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error(message),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        AppSnackBars.error('Failed to delete account. Please try again.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        centerTitle: true,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.brown.shade700,
              Colors.brown.shade400,
              const Color(0xFFF5F0EB),
            ],
            stops: const [0.0, 0.3, 0.6],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.96, end: 1.0),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                builder: (context, scale, child) {
                  return Transform.scale(
                    scale: scale,
                    child: child,
                  );
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8F0),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.brown.shade900.withOpacity(0.12),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 8),
                          Center(child: _buildProfileAvatar()),
                          const SizedBox(height: 16),
                          const Center(
                            child: Text(
                              'Your Profile',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            controller: _nameController,
                            decoration: _fieldDecoration(
                              label: 'Full Name',
                              icon: Icons.person_outline,
                              hint: 'Enter your full name',
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            readOnly: true,
                            decoration: _fieldDecoration(
                              label: 'Email',
                              icon: Icons.email_outlined,
                            ).copyWith(
                              helperText:
                                  'Use "Change email" to update your address',
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _showChangeEmailDialog,
                              child: const Text('Change email'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: _fieldDecoration(
                              label: 'Contact Number',
                              icon: Icons.phone_outlined,
                              hint: 'Enter your contact number',
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your contact number';
                              }
                              final phoneRegex = RegExp(r'^[0-9+\-\s]{7,}$');
                              if (!phoneRegex.hasMatch(value.trim())) {
                                return 'Please enter a valid contact number';
                              }
                              return null;
                            },
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _showChangePasswordDialog,
                              child: const Text('Change password'),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed:
                                  _isSaving || !_hasProfileChanges ? null : _saveProfile,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.brown[400],
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: _isSaving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child:
                                          CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Text('Save Changes'),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _confirmLogout,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.brown[200],
                                foregroundColor: Colors.brown[900],
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: const Text('Logout'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: TextButton(
                              onPressed: _confirmDeleteAccount,
                              child: Text(
                                'Delete account',
                                style: TextStyle(
                                  color: Colors.brown.shade700,
                                  fontWeight: FontWeight.w500,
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
            ),
          ),
        ),
      ),
    );
  }
}
