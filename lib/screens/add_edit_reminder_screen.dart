import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/reminder.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../services/scheduled_email_service.dart';

class AddEditReminderScreen extends StatefulWidget {
  const AddEditReminderScreen({super.key, this.existing});

  final Reminder? existing;

  @override
  State<AddEditReminderScreen> createState() => _AddEditReminderScreenState();
}

class _AddEditReminderScreenState extends State<AddEditReminderScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _notesCtrl;
  DateTime? _dueAt;
  ReminderPriority _priority = ReminderPriority.normal;
  ReminderCategory _category = ReminderCategory.task;
  ReminderRecurrence _recurrence = ReminderRecurrence.none;
  bool _favorite = false;
  bool _busy = false;

  bool _whatsAppEnabled = false;
  late final TextEditingController _waPhoneCtrl;
  late final TextEditingController _waMessageCtrl;

  bool _emailEnabled = false;
  late final TextEditingController _emailToCtrl;
  late final TextEditingController _emailSubjectCtrl;
  late final TextEditingController _emailBodyCtrl;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _dueAt = e?.dueAt;
    _priority = e?.priority ?? ReminderPriority.normal;
    _category = e?.category ?? ReminderCategory.task;
    _recurrence = e?.recurrence ?? ReminderRecurrence.none;
    _favorite = e?.isFavorite ?? false;
    _waPhoneCtrl = TextEditingController(text: e?.whatsappPhone ?? '');
    _waMessageCtrl = TextEditingController(text: e?.whatsappMessage ?? '');
    _whatsAppEnabled = e?.hasWhatsApp ?? false;
    _emailToCtrl = TextEditingController(text: e?.emailTo ?? '');
    _emailSubjectCtrl = TextEditingController(text: e?.emailSubject ?? '');
    _emailBodyCtrl = TextEditingController(text: e?.emailBody ?? '');
    _emailEnabled = e?.hasEmail ?? false;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    _waPhoneCtrl.dispose();
    _waMessageCtrl.dispose();
    _emailToCtrl.dispose();
    _emailSubjectCtrl.dispose();
    _emailBodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickRecurrence() async {
    final picked = await showModalBottomSheet<ReminderRecurrence>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Repeat',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            for (final r in ReminderRecurrence.values)
              ListTile(
                leading: Icon(
                  r == ReminderRecurrence.none ? Icons.do_not_disturb_on : Icons.repeat,
                ),
                title: Text(r.label),
                trailing: _recurrence == r
                    ? Icon(Icons.check, color: Theme.of(ctx).colorScheme.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, r),
              ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _recurrence = picked);
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _dueAt ?? now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365 * 5)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt ?? now),
    );
    if (time == null) return;
    setState(() {
      _dueAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final uid = context.read<AuthService>().user!.uid;
    final service = FirestoreService(uid);

    try {
      final waPhone = _whatsAppEnabled ? _waPhoneCtrl.text.trim() : '';
      final waMessage = _whatsAppEnabled ? _waMessageCtrl.text.trim() : '';
      final hasWa = waPhone.isNotEmpty && waMessage.isNotEmpty;

      final emTo = _emailEnabled ? _emailToCtrl.text.trim() : '';
      final emSubject = _emailEnabled ? _emailSubjectCtrl.text.trim() : '';
      final emBody = _emailEnabled ? _emailBodyCtrl.text.trim() : '';
      final hasEmail = emTo.isNotEmpty && emSubject.isNotEmpty && emBody.isNotEmpty;

      Reminder reminder;
      if (_isEdit) {
        reminder = widget.existing!.copyWith(
          title: _titleCtrl.text.trim(),
          notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
          dueAt: _dueAt,
          clearDueAt: _dueAt == null,
          priority: _priority,
          category: _category,
          recurrence: _recurrence,
          isFavorite: _favorite,
          whatsappPhone: hasWa ? waPhone : null,
          whatsappMessage: hasWa ? waMessage : null,
          clearWhatsApp: !hasWa,
          emailTo: hasEmail ? emTo : null,
          emailSubject: hasEmail ? emSubject : null,
          emailBody: hasEmail ? emBody : null,
          clearEmail: !hasEmail,
        );
        await service.update(reminder);
      } else {
        reminder = await service.create(
          title: _titleCtrl.text.trim(),
          notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
          dueAt: _dueAt,
          priority: _priority,
          category: _category,
          recurrence: _recurrence,
          isFavorite: _favorite,
          whatsappPhone: hasWa ? waPhone : null,
          whatsappMessage: hasWa ? waMessage : null,
          emailTo: hasEmail ? emTo : null,
          emailSubject: hasEmail ? emSubject : null,
          emailBody: hasEmail ? emBody : null,
        );
      }

      await NotificationService.instance.cancelReminder(reminder.id);
      await ScheduledEmailService.cancel(reminder.id);
      if (_dueAt != null) {
        await NotificationService.instance.scheduleReminder(
          id: reminder.id,
          title: reminder.title,
          body: reminder.notes,
          when: _dueAt!,
          recurrence: _recurrence,
          whatsappPhone: reminder.whatsappPhone,
          whatsappMessage: reminder.whatsappMessage,
          emailTo: reminder.emailTo,
          emailSubject: reminder.emailSubject,
          emailBody: reminder.emailBody,
        );
        if (reminder.hasEmail) {
          await ScheduledEmailService.schedule(
            reminderId: reminder.id,
            when: _dueAt!,
            to: reminder.emailTo!,
            subject: reminder.emailSubject!,
            body: reminder.emailBody!,
          );
        }
      }
      if (!mounted) return;
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save: $e')),
      );
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit reminder' : 'New reminder'),
        actions: [
          IconButton(
            icon: Icon(_favorite ? Icons.star : Icons.star_border,
                color: _favorite ? Colors.amber.shade600 : null),
            onPressed: () => setState(() => _favorite = !_favorite),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titleCtrl,
                  autofocus: !_isEdit,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    hintText: 'e.g. Call the dentist',
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.schedule),
                    title: Text(
                      _dueAt == null
                          ? 'Add date & time'
                          : DateFormat('EEE, d MMM y • HH:mm').format(_dueAt!),
                    ),
                    trailing: _dueAt == null
                        ? const Icon(Icons.chevron_right)
                        : IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => setState(() => _dueAt = null),
                          ),
                    onTap: _pickDateTime,
                  ),
                ),
                if (_dueAt != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.repeat),
                      title: const Text('Repeat'),
                      subtitle: Text(_recurrence.label),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _pickRecurrence,
                    ),
                  ),
                const SizedBox(height: 16),
                Text('Priority', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<ReminderPriority>(
                  segments: const [
                    ButtonSegment(
                      value: ReminderPriority.low,
                      label: Text('Low'),
                      icon: Icon(Icons.arrow_downward),
                    ),
                    ButtonSegment(
                      value: ReminderPriority.normal,
                      label: Text('Normal'),
                      icon: Icon(Icons.remove),
                    ),
                    ButtonSegment(
                      value: ReminderPriority.high,
                      label: Text('High'),
                      icon: Icon(Icons.arrow_upward),
                    ),
                  ],
                  selected: {_priority},
                  onSelectionChanged: (s) => setState(() => _priority = s.first),
                ),
                const SizedBox(height: 16),
                Text('Category', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ReminderCategory.values
                      .map((c) => ChoiceChip(
                            label: Text(_labelFor(c)),
                            selected: _category == c,
                            onSelected: (_) =>
                                setState(() => _category = c),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 20),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                          secondary: const Icon(Icons.chat),
                          title: const Text('Prepare a WhatsApp message'),
                          subtitle: const Text(
                            'Tap "Send via WhatsApp" on the reminder later to '
                            'open WhatsApp with the message ready.',
                          ),
                          value: _whatsAppEnabled,
                          onChanged: (v) => setState(() => _whatsAppEnabled = v),
                        ),
                        if (_whatsAppEnabled) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: _waPhoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Phone (with country code)',
                              hintText: 'e.g. 27821234567',
                              prefixIcon: Icon(Icons.phone),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _waMessageCtrl,
                            maxLines: 3,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Message',
                              hintText: 'Hi! Just checking in…',
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              'WhatsApp does not allow apps to auto-send. '
                              'When the reminder fires, you tap "Send" once '
                              'and WhatsApp opens with the message ready.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                          secondary: const Icon(Icons.email),
                          title: const Text('Schedule an email'),
                          subtitle: const Text(
                            'When the reminder fires, tap "Send Email" on the '
                            'notification — it sends instantly via your Gmail.',
                          ),
                          value: _emailEnabled,
                          onChanged: (v) => setState(() => _emailEnabled = v),
                        ),
                        if (_emailEnabled) ...[
                          const SizedBox(height: 8),
                          TextField(
                            controller: _emailToCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'To',
                              hintText: 'recipient@example.com',
                              prefixIcon: Icon(Icons.alternate_email),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _emailSubjectCtrl,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Subject',
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _emailBodyCtrl,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Message',
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              'Requires Gmail connection. Go to Settings → '
                              'Connect Gmail to enable.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_isEdit ? 'Save changes' : 'Create reminder'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _labelFor(ReminderCategory c) {
    switch (c) {
      case ReminderCategory.task:
        return 'Task';
      case ReminderCategory.favorite:
        return 'Favorite';
      case ReminderCategory.note:
        return 'Note';
      case ReminderCategory.personal:
        return 'Personal';
      case ReminderCategory.work:
        return 'Work';
      case ReminderCategory.other:
        return 'Other';
    }
  }
}
