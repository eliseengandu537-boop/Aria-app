import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/purchase_service.dart';
import '../services/subscription_service.dart';

class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subs = context.watch<SubscriptionService>();
    final purchases = context.watch<PurchaseService>();
    final product = purchases.products.isEmpty ? null : purchases.products.first;

    return Scaffold(
      appBar: AppBar(title: const Text('Aria Premium')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 88,
                height: 88,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(
                  Icons.workspace_premium,
                  size: 48,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Unlock everything',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Get the most out of Aria with Premium.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 32),
              const _Benefit(
                icon: Icons.all_inclusive,
                title: 'Unlimited reminders',
                description: 'No more 10-reminder cap. Plan as much as you want.',
              ),
              const _Benefit(
                icon: Icons.block,
                title: 'No ads',
                description: 'A clean, distraction-free experience.',
              ),
              const _Benefit(
                icon: Icons.cloud_sync,
                title: 'Cloud sync',
                description:
                    'Your reminders stay in sync across all your devices.',
              ),
              const _Benefit(
                icon: Icons.support_agent,
                title: 'Priority support',
                description: 'Get faster responses when you need help.',
              ),
              const SizedBox(height: 32),
              if (subs.isPremium)
                Card(
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle,
                            color: theme.colorScheme.onPrimaryContainer),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "You're a Premium member. Thank you!",
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                FilledButton(
                  onPressed: purchases.isLoading || !purchases.isAvailable
                      ? null
                      : () => purchases.buyPremium(),
                  child: Text(
                    product == null
                        ? 'Upgrade to Premium'
                        : 'Upgrade — ${product.price}',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => purchases.restorePurchases(),
                  child: const Text('Restore purchases'),
                ),
                if (purchases.error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    purchases.error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                if (!purchases.isAvailable) ...[
                  const SizedBox(height: 12),
                  Text(
                    'In-app purchases are not available on this device or '
                    "this build. They'll work after you publish to Play Store "
                    'and set up the product in Play Console.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 20),
              Text(
                'Subscription renews automatically. Cancel anytime in your '
                'Google Play account.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.colorScheme.secondaryContainer,
            ),
            child: Icon(icon, color: theme.colorScheme.onSecondaryContainer),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
