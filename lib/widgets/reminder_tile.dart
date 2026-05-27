import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/reminder.dart';
import '../services/whatsapp_launcher.dart';

class ReminderTile extends StatelessWidget {
  const ReminderTile({
    super.key,
    required this.reminder,
    required this.onToggleDone,
    required this.onToggleFavorite,
    required this.onTap,
    required this.onDelete,
  });

  final Reminder reminder;
  final VoidCallback onToggleDone;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dueText = reminder.dueAt == null
        ? null
        : DateFormat('EEE, d MMM • HH:mm').format(reminder.dueAt!);
    final overdue = reminder.dueAt != null &&
        !reminder.isDone &&
        reminder.dueAt!.isBefore(DateTime.now());

    return Dismissible(
      key: ValueKey(reminder.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.delete_outline,
            color: theme.colorScheme.onErrorContainer),
      ),
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _Check(checked: reminder.isDone, onTap: onToggleDone),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reminder.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          decoration: reminder.isDone
                              ? TextDecoration.lineThrough
                              : null,
                          color: reminder.isDone
                              ? theme.colorScheme.onSurfaceVariant
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      if (reminder.notes != null &&
                          reminder.notes!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          reminder.notes!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      if (dueText != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.schedule,
                              size: 14,
                              color: overdue
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              dueText,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: overdue
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: overdue
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            ),
                            if (reminder.recurrence !=
                                ReminderRecurrence.none) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.repeat,
                                size: 14,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                reminder.recurrence.shortLabel,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (reminder.hasWhatsApp)
                  IconButton(
                    tooltip: 'Send via WhatsApp',
                    icon: const Icon(Icons.chat, color: Color(0xFF25D366)),
                    onPressed: () async {
                      final ok = await WhatsAppLauncher.open(
                        phone: reminder.whatsappPhone!,
                        message: reminder.whatsappMessage!,
                      );
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Could not open WhatsApp. Is it installed?',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                IconButton(
                  icon: Icon(
                    reminder.isFavorite ? Icons.star : Icons.star_border,
                    color: reminder.isFavorite
                        ? Colors.amber.shade600
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  onPressed: onToggleFavorite,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.checked, required this.onTap});
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: checked ? theme.colorScheme.primary : Colors.transparent,
          border: Border.all(
            color: checked
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
            width: 2,
          ),
        ),
        child: checked
            ? Icon(Icons.check,
                size: 18, color: theme.colorScheme.onPrimary)
            : null,
      ),
    );
  }
}
