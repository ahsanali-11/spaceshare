import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase_service.dart';
import '../domain/models.dart';
import '../providers/app_providers.dart';
import 'home_screen.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final name = TextEditingController();
  bool creating = false;
  bool loading = false;
  UserRole role = UserRole.renter;

  // validate form fields before hitting firebase auth
  Future<void> submit() async {
    final trimmedEmail = email.text.trim();
    final trimmedName = name.text.trim();
    final rawPassword = password.text;

    if (creating && trimmedName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your full name.')),
      );
      return;
    }
    if (trimmedEmail.isEmpty || !trimmedEmail.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address.')),
      );
      return;
    }
    if (rawPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your password.')),
      );
      return;
    }
    if (creating && rawPassword.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password must be at least 6 characters.'),
        ),
      );
      return;
    }

    // sign up or log in, then load or create the user's firestore profile
    setState(() => loading = true);
    try {
      final service = FirebaseService();
      final credential = creating
          ? await service.signUp(trimmedEmail, rawPassword)
          : await service.signIn(trimmedEmail, rawPassword);

      final user = credential.user;
      if (user == null) {
        throw Exception('No user returned from Firebase.');
      }
      final uid = user.uid;
      AppUser? profile;
      if (creating) {
        profile = AppUser(
          id: uid,
          name: trimmedName,
          email: trimmedEmail,
          role: role,
        );
        await service.saveUser(profile);
      } else {
        profile = await service.getUser(uid);
        if (profile == null) {
          profile = AppUser(
            id: uid,
            name: (user.displayName?.trim().isNotEmpty ?? false)
                ? user.displayName!.trim()
                : 'SpaceShare user',
            email: trimmedEmail,
            role: UserRole.renter,
          );
          await service.saveUser(profile);
        } else if (profile.id.isEmpty || profile.email.isEmpty || profile.name.isEmpty) {
          profile = profile.copyWith(
            id: profile.id.isEmpty ? uid : profile.id,
            name: profile.name.isEmpty
                ? ((user.displayName?.trim().isNotEmpty ?? false)
                    ? user.displayName!.trim()
                    : 'SpaceShare user')
                : profile.name,
            email: profile.email.isEmpty ? trimmedEmail : profile.email,
          );
          await service.saveUser(profile);
        }
      }
      ref.read(currentUserProvider.notifier).state = profile;
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => HomeScreen(user: profile!)),
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('[${e.code}] ${e.message ?? 'Authentication failed'}')),
        );
      }
    } on FirebaseException catch (e) {
      final hint = e.code == 'unavailable'
          ? 'Firestore is unreachable (client offline). Ensure Cloud Firestore is created in Firebase Console and not blocked by an ad blocker, firewall, or VPN.'
          : (e.message ?? 'Firebase error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('[${e.code}] $hint')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not sign in: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF12345A).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.home_work_rounded,
                        size: 52,
                        color: Color(0xFF12345A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'SpaceShare',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF12345A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rooms & event venues, simplified',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF64748B),
                        ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            creating ? 'Create your account' : 'Welcome back',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 16),
                          if (creating) ...[
                            TextField(
                              controller: name,
                              decoration: const InputDecoration(
                                labelText: 'Full name',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.email_outlined),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: password,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Password',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                          ),
                          if (creating) ...[
                            const SizedBox(height: 12),
                            DropdownButtonFormField<UserRole>(
                              initialValue: role,
                              decoration: const InputDecoration(
                                labelText: 'I want to',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              items: UserRole.values
                                  .where((r) => r != UserRole.admin)
                                  .map(
                                    (r) => DropdownMenuItem(
                                      value: r,
                                      child: Text(
                                        r == UserRole.renter
                                            ? 'Rent spaces'
                                            : 'List my space',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => role = v ?? UserRole.renter),
                            ),
                          ],
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: loading ? null : submit,
                            child: Text(
                              loading
                                  ? 'Please wait...'
                                  : (creating ? 'Create account' : 'Login'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: loading
                        ? null
                        : () => setState(() => creating = !creating),
                    child: Text(
                      creating
                          ? 'Already have an account? Login'
                          : 'New to SpaceShare? Sign up',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
