import 'package:device_calendar/device_calendar.dart' as dc;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/reminder.dart';
import '../services/auth_service.dart';
import '../services/calendar_service.dart';
import '../services/firestore_service.dart';
import '../widgets/empty_state.dart';

/// One unified timeline that interleaves reminders and phone calendar events
/// for a chosen day.
class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  late Future<List<dc.Event>> _eventsFuture;
  DateTime _day = DateTime.now();

  @override
  void initState() {
    super.initState();
    _eventsFuture = _loadEvents();
  }

  Future<List<dc.Event>> _loadEvents() {
    final cal = context.read<CalendarService>();
    if (!cal.hasPermission) return Future.value(const []);
    final start = DateTime(_day.year, _day.month, _day.day);
    final end = start.add(const Duration(days: 1));
    return cal.listEvents(from: start, to: end);
  }

  void _reload() {
    setState(() {
      _eventsFuture = _loadEvents();
    });
  }

  void _shiftDay(int delta) {
    setState(() {
      _day = _day.add(Duration(days: delta));
      _eventsFuture = _loadEvents();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cal = context.watch<CalendarService>();
    final auth = context.watch<AuthService>();
    final dayLabel = _isToday(_day)
        ? 'Today'
        : _isTomorrow(_day)
            ? 'Tomorrow'
            : DateFormat('EEEE, d MMMM').format(_day);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: cal.hasPermission ? _reload : null,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _shiftDay(-1),
                ),
                Expanded(
                  child: Text(
                    dayLabel,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _shiftDay(1),
                ),
              ],
            ),
          ),
          if (!cal.hasPermission)
            _ConnectCalendarBanner(
              busy: cal.isBusy,
              onConnect: () async {
                final ok = await cal.requestPermission();
                if (ok) _reload();
              },
            ),
          Expanded(
            child: StreamBuilder<List<Reminder>>(
              stream: FirestoreService(auth.user!.uid).watchAll(),
              builder: (context, remSnap) {
                final reminders = remSnap.data ?? const <Reminder>[];
                return FutureBuilder<List<dc.Event>>(
                  future: _eventsFuture,
                  builder: (context, evSnap) {
                    final events = evSnap.data ?? const <dc.Event>[];
                    final items = _buildTimeline(events, reminders);
                    if (items.isEmpty) {
                      return EmptyState(
                        icon: Icons.event_available,
                        title: 'Nothing scheduled',
                        message: cal.hasPermission
                            ? 'You have no events or reminders on this day.'
                            : 'Grant calendar permission to see your full agenda.',
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (ctx, i) => items[i],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  bool _isToday(DateTime d) {
    final n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  bool _isTomorrow(DateTime d) {
    final n = DateTime.now().add(const Duration(days: 1));
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  List<Widget> _buildTimeline(List<dc.Event> events, List<Reminder> reminders) {
    final dayStart = DateTime(_day.year, _day.month, _day.day);
    final dayEnd = dayStart.add(const Duration(days: 1));

    final remindersForDay = reminders.where((r) {
      if (r.dueAt == null) return false;
      return r.dueAt!.isAfter(dayStart) && r.dueAt!.isBefore(dayEnd);
    }).toList();

    final items = <_TimedItem>[];
    for (final e in events) {
      final when = e.start;
      if (when == null) continue;
      items.add(_TimedItem.event(when, e));
    }
    for (final r in remindersForDay) {
      items.add(_TimedItem.reminder(r.dueAt!, r));
    }
    items.sort((a, b) => a.when.compareTo(b.when));
    return items.map((it) => _AgendaTile(item: it)).toList();
  }
}

class _TimedItem {
  _TimedItem.event(this.when, this.event) : reminder = null;
  _TimedItem.reminder(this.when, this.reminder) : event = null;

  final DateTime when;
  final dc.Event? event;
  final Reminder? reminder;

  bool get isEvent => event != null;
}

class _AgendaTile extends StatelessWidget {
  const _AgendaTile({required this.item});
  final _TimedItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final time = DateFormat('HH:mm').format(item.when);
    final isEvent = item.isEvent;
    final title = isEvent
        ? (item.event!.title ?? '(no title)')
        : item.reminder!.title;
    final icon = isEvent ? Icons.event : Icons.notifications_active;
    final color = isEvent
        ? theme.colorScheme.tertiaryContainer
        : theme.colorScheme.primaryContainer;
    final onColor = isEvent
        ? theme.colorScheme.onTertiaryContainer
        : theme.colorScheme.onPrimaryContainer;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 52,
              child: Text(time, style: theme.textTheme.titleSmall),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: onColor, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  Text(
                    isEvent ? 'Calendar event' : 'Reminder',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectCalendarBanner extends StatelessWidget {
  const _ConnectCalendarBanner({required this.onConnect, required this.busy});
  final VoidCallback onConnect;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.calendar_month,
              color: theme.colorScheme.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Allow access to your phone calendar to see your full day in one place.',
              style: TextStyle(color: theme.colorScheme.onSecondaryContainer),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(80, 44),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            onPressed: busy ? null : onConnect,
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Allow'),
          ),
        ],
      ),
    );
  }
}
