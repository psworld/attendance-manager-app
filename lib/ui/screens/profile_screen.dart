import 'package:attendance_manager_app/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (user != null)
              ...[
                const Text('User Details', style: TextStyle(fontWeight: FontWeight.bold)),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: Text(user.displayName),
                  subtitle: const Text('Display Name'),
                ),
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: Text(user.email),
                  subtitle: const Text('Email'),
                ),
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: Text(user.id, style: const TextStyle(fontSize: 12)),
                  subtitle: const Text('User ID'),
                ),
              ]
            else
              const Text('Not logged in.'),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: () {
                  // Pop screen before logging out to avoid errors
                  Navigator.of(context).pop();
                  authProvider.signOut();
                },
                child: const Text('Logout'),
              ),
            )
          ],
        ),
      ),
    );
  }
}
