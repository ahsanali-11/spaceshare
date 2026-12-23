import 'package:flutter/material.dart';
import '../core/profile_avatar.dart';
import 'package:image_picker/image_picker.dart';
import 'explore_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  bool uploading = false;
  Future<void> choosePhoto(AppUser user) async {
    setState(() => uploading = true);
    try {
      final file = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 600,
          maxHeight: 600,
          imageQuality: 75);
      // The user may cancel or leave this screen while the gallery is open.
      if (file == null || !mounted) return;
      final url =
          await ref.read(repositoryProvider).uploadProfileImage(user.id, file);
      if (!mounted) return;
      final current = ref.read(currentUserProvider) ?? widget.user;
      // Only update the profile if the same person is still signed in.
      if (current.id != user.id) return;
      ref.read(currentUserProvider.notifier).state =
          current.copyWith(profileImageUrl: url);
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo updated.')));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    } finally {
      if (mounted) setState(() => uploading = false);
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
                  ProfileAvatar(activeUser.profileImageUrl, size: 88),
                  TextButton.icon(
                      onPressed:
                          uploading ? null : () => choosePhoto(activeUser),
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: Text(uploading
                          ? 'Uploading...'
                          : activeUser.profileImageUrl.isEmpty
                              ? 'Upload photo'
                              : 'Change photo')),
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
          if (activeUser.role == UserRole.renter)
            Card(
                child: ListTile(
                    leading: const Icon(Icons.bookmark_border),
                    title: const Text('Saved spaces'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                const ExploreScreen(savedOnly: true))))),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            // sign out of firebase and clear local user state
            onPressed: () async {
              await ref.read(repositoryProvider).signOut();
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
