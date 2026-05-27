import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reminder.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../services/subscription_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/reminder_tile.dart';
import 'add_edit_reminder_screen.dart';
import 'agenda_screen.dart';
import 'ai_chat_screen.dart';
import 'premium_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  FirestoreService _service(BuildContext context) {
    final uid = context.read<AuthService>().user!.uid;
    return FirestoreService(uid);
  }

  Future<void> _onAdd() async {
    final subs = context.read<SubscriptionService>();
    final service = _service(context);
    final count = await service.count();
    if (!mounted) return;

    if (!subs.canAddMore(count)) {
      _showLimitReached();
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddEditReminderScreen()),
    );
  }

  void _showLimitReached() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Free plan limit reached'),
        content: const Text(
          'You can have up to 10 reminders on the free plan. '
          'Upgrade to Premium for unlimited reminders, no ads, '
          'and cloud sync across devices.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PremiumScreen()),
              );
            },
            child: const Text('See Premium'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subs = context.watch<SubscriptionService>();
    final auth = context.watch<AuthService>();
    final service = FirestoreService(auth.user!.uid);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aria'),
        actions: [
          IconButton(
            tooltip: 'Agenda',
            icon: const Icon(Icons.calendar_today),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AgendaScreen()),
            ),
          ),
          IconButton(
            tooltip: 'AI Assistant',
            icon: const Icon(Icons.auto_awesome),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AiChatScreen()),
            ),
          ),
          if (!subs.isPremium)
            IconButton(
              tooltip: 'Upgrade',
              icon: const Icon(Icons.workspace_premium),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PremiumScreen()),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Today'),
            Tab(text: 'All'),
            Tab(text: 'Favorites'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Reminder>>(
              stream: service.watchAll(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Text('Error: ${snap.error}',
                        style: TextStyle(color: theme.colorScheme.error)),
                  );
                }
                final all = snap.data ?? const [];
                return TabBarView(
                  controller: _tabController,
                  children: [
                    _ReminderList(
                      reminders: _filterToday(all),
                      service: service,
                      emptyTitle: 'Nothing for today',
                      emptyMessage: 'Tap + to add a reminder for today.',
                    ),
                    _ReminderList(
                      reminders: all,
                      service: service,
                      emptyTitle: 'No reminders yet',
                      emptyMessage: 'Tap + to create your first reminder.',
                    ),
                    _ReminderList(
                      reminders: all.where((r) => r.isFavorite).toList(),
                      service: service,
                      emptyTitle: 'No favorites yet',
                      emptyMessage:
                          'Tap the star on any reminder to favorite it.',
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _onAdd,
        icon: const Icon(Icons.add),
        label: const Text('New'),
      ),
    );
  }

  List<Reminder> _filterToday(List<Reminder> all) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    return all.where((r) {
      if (r.dueAt == null) return false;
      return r.dueAt!.isAfter(todayStart) && r.dueAt!.isBefore(todayEnd);
    }).toList();
  }
}

class _ReminderList extends StatelessWidget {
  const _ReminderList({
    required this.reminders,
    required this.service,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  final List<Reminder> reminders;
  final FirestoreService service;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (reminders.isEmpty) {
      return EmptyState(
        icon: Icons.task_alt,
        title: emptyTitle,
        message: emptyMessage,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: reminders.length,
      itemBuilder: (context, i) {
        final r = reminders[i];
        return ReminderTile(
          reminder: r,
          onToggleDone: () => service.toggleDone(r),
          onToggleFavorite: () => service.toggleFavorite(r),
          onDelete: () async {
            await service.delete(r.id);
            await NotificationService.instance.cancelReminder(r.id);
          },
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddEditReminderScreen(existing: r),
            ),
          ),
        );
      },
    );
  }
}
