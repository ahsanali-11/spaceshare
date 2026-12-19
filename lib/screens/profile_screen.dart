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
  bool _switchingRole = false;
  bool _uploadingPhoto = false;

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

  Future<void> _toggleRole(AppUser currentUser, bool toOwner) async {
    final nextRole = toOwner ? UserRole.owner : UserRole.renter;
    if (currentUser.role == nextRole || _switchingRole) return;

    setState(() => _switchingRole = true);
    try {
      final updatedUser = currentUser.copyWith(role: nextRole);
      await FirebaseService().saveUser(updatedUser);
      ref.read(currentUserProvider.notifier).state = updatedUser;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            toOwner ? 'Switched to Owner mode' : 'Switched to Renter mode',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not switch mode: $e')),
      );
    } finally {
      if (mounted) setState(() => _switchingRole = false);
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
          Center(
            child: GestureDetector(
              onTap: _uploadingPhoto
                  ? null
                  : () => _pickProfilePhoto(activeUser),
              child: Stack(
                children: [
                  ClipOval(
                    child: activeUser.photoUrl.isNotEmpty
                        ? SpaceImage(
                            source: activeUser.photoUrl,
                            width: 84,
                            height: 84,
                            fallbackIconSize: 40,
                          )
                        : const CircleAvatar(
                            radius: 42,
                            child: Icon(Icons.person, size: 42),
                          ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: CircleAvatar(
                      radius: 14,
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
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              activeUser.name,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Center(child: Text(activeUser.email)),
          const SizedBox(height: 20),
          Card(
            child: ListTile(
              leading: const Icon(Icons.verified_user_outlined),
              title: const Text('Trust Score'),
              trailing: Text('${activeUser.trustScore}/100'),
            ),
          ),
          Card(
            child: SwitchListTile(
              secondary: Icon(
                isOwner ? Icons.dashboard_outlined : Icons.search,
              ),
              title: const Text('Owner mode'),
              subtitle: Text(
                isOwner
                    ? 'Active: Manage listings & requests'
                    : 'Active: Renter mode (Browse & book spaces)',
              ),
              value: isOwner,
              onChanged: _switchingRole
                  ? null
                  : (value) => _toggleRole(activeUser, value),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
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
