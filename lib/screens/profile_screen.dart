import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/space_image.dart';
import '../data/firebase_service.dart';
import '../domain/models.dart';
import '../providers/app_providers.dart';
import 'auth_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, required this.user});
  final AppUser user;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _uploadingPhoto = false;

  // let the user pick a new profile photo from gallery and save it to firestore
  Future<void> _pickProfilePhoto(AppUser currentUser) async {
    if (_uploadingPhoto) return;
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      imageQuality: 70,
    );
    if (picked == null) return;

    setState(() => _uploadingPhoto = true);
    try {
      final service = FirebaseService();
      final photoUrl = await service.uploadProfileImage(currentUser.id, picked);
      final updatedUser = currentUser.copyWith(photoUrl: photoUrl);
      await service.saveUser(updatedUser);
      ref.read(currentUserProvider.notifier).state = updatedUser;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile picture updated.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update photo: $e')),
      );
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeUser = ref.watch(currentUserProvider) ?? widget.user;
    final isOwner = activeUser.role == UserRole.owner;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _uploadingPhoto
                        ? null
                        : () => _pickProfilePhoto(activeUser),
                    child: Stack(
                      children: [
                        ClipOval(
                          child: activeUser.photoUrl.isNotEmpty
                              ? SpaceImage(
                                  source: activeUser.photoUrl,
                                  width: 88,
                                  height: 88,
                                  fallbackIconSize: 40,
                                )
                              : const CircleAvatar(
                                  radius: 44,
                                  child: Icon(Icons.person, size: 44),
                                ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 15,
                            backgroundColor: const Color(0xFF12345A),
                            child: _uploadingPhoto
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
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
                  ),
                  const SizedBox(height: 12),
                  Text(
                    activeUser.name,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    activeUser.email,
                    style: const TextStyle(color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.verified_user_outlined,
                color: Color(0xFF159D98),
              ),
              title: const Text('Trust Score'),
              trailing: Text(
                '${activeUser.trustScore}/100',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: Icon(
                activeUser.role == UserRole.admin
                    ? Icons.admin_panel_settings_outlined
                    : (isOwner ? Icons.dashboard_outlined : Icons.search),
                color: const Color(0xFF12345A),
              ),
              title: const Text('Account type'),
              subtitle: Text(
                activeUser.role == UserRole.admin
                    ? 'Admin (Full system overview)'
                    : (isOwner
                        ? 'Owner (Manage listings & requests)'
                        : 'Renter (Browse & book spaces)'),
              ),
              trailing: Chip(
                label: Text(
                  activeUser.role.name.toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            // sign out of firebase and clear local user state
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              ref.read(currentUserProvider.notifier).state = null;
              ref.invalidate(ownerSpacesProvider(activeUser.id));
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (_) => false,
                );
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
