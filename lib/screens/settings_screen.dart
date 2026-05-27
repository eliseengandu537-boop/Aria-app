import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/email_service.dart';
import '../services/subscription_service.dart';
import 'onboarding_screen.dart';
import 'premium_screen.dart';

void _showAiSetup(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Set up the AI Assistant'),
      content: const SingleChildScrollView(
        child: Text(
          'Aria uses Google Gemini for the AI assistant.\n\n'
          'To enable it:\n'
          '1. Open https://aistudio.google.com/app/apikey\n'
          '2. Sign in with your Google account\n'
          '3. Tap "Create API key"\n'
          '4. Copy the key (starts with "AIza…")\n'
          '5. Paste it into lib/config/ai_config.dart and rebuild the app\n\n'
          'The free tier gives you 1500 requests per day — more than enough '
          'for daily personal use.\n\n'
          'Before publishing to the Play Store, the key needs to be moved '
          'to a server (Firebase Cloud Function) so it does not ship in '
          'the APK. We can do that together later.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Got it'),
        ),
      ],
    ),
  );
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthService>();
    final subs = context.watch<SubscriptionService>();
    final email = auth.user?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  email.isEmpty ? '?' : email[0].toUpperCase(),
                  style: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              title: Text(email),
              subtitle: Text(subs.isPremium ? 'Premium plan' : 'Free plan'),
            ),
          ),
          const SizedBox(height: 12),
          if (!subs.isPremium)
            Card(
              color: theme.colorScheme.primaryContainer,
              child: ListTile(
                leading: Icon(Icons.workspace_premium,
                    color: theme.colorScheme.onPrimaryContainer),
                title: Text(
                  'Upgrade to Premium',
                  style: TextStyle(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Unlimited reminders, no ads, cloud sync',
                  style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
                ),
                trailing: Icon(Icons.chevron_right,
                    color: theme.colorScheme.onPrimaryContainer),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PremiumScreen()),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Edit your profile'),
                  subtitle: const Text(
                      'Tell Aria more about you so it can help better.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final uid = context.read<AuthService>().user!.uid;
                    final profile = await UserProfileService(uid).get();
                    if (!context.mounted) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            OnboardingScreen(existing: profile),
                      ),
                    );
                  },
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.auto_awesome),
                  title: const Text('AI Assistant setup'),
                  subtitle:
                      const Text('How to get your free Gemini API key.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showAiSetup(context),
                ),
                const Divider(height: 0),
                Consumer<EmailService>(
                  builder: (ctx, email, _) => ListTile(
                    leading: const Icon(Icons.email_outlined),
                    title: const Text('Gmail account'),
                    subtitle: Text(
                      email.isSignedIn
                          ? 'Connected: ${email.accountEmail}'
                          : 'Connect your Gmail to send scheduled emails.',
                    ),
                    trailing: email.isSignedIn
                        ? TextButton(
                            onPressed: () => email.signOut(),
                            child: const Text('Disconnect'),
                          )
                        : FilledButton(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(90, 40),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                            ),
                            onPressed: email.isSigningIn
                                ? null
                                : () => email.signIn(),
                            child: email.isSigningIn
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('Connect'),
                          ),
                  ),
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Notification permissions'),
                  subtitle:
                      const Text('Make sure reminders can alert you on time.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Open system settings to manage permissions.',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 0),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('About'),
                  subtitle: const Text('Version 1.0.0'),
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'Aria',
                      applicationVersion: '1.0.0',
                      applicationLegalese: '© 2026',
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(Icons.logout, color: theme.colorScheme.error),
              title: Text('Sign out',
                  style: TextStyle(color: theme.colorScheme.error)),
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Sign out?'),
                    content:
                        const Text('You can sign back in anytime.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Sign out'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await auth.signOut();
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
