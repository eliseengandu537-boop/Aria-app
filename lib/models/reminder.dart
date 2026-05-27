import 'package:cloud_firestore/cloud_firestore.dart';

enum ReminderPriority { low, normal, high }

enum ReminderCategory { task, favorite, note, personal, work, other }

enum ReminderRecurrence { none, daily, weekly, monthly, yearly }

extension ReminderRecurrenceX on ReminderRecurrence {
  String get label {
    switch (this) {
      case ReminderRecurrence.none:
        return 'Does not repeat';
      case ReminderRecurrence.daily:
        return 'Every day';
      case ReminderRecurrence.weekly:
        return 'Every week';
      case ReminderRecurrence.monthly:
        return 'Every month';
      case ReminderRecurrence.yearly:
        return 'Every year';
    }
  }

  String get shortLabel {
    switch (this) {
      case ReminderRecurrence.none:
        return 'One-time';
      case ReminderRecurrence.daily:
        return 'Daily';
      case ReminderRecurrence.weekly:
        return 'Weekly';
      case ReminderRecurrence.monthly:
        return 'Monthly';
      case ReminderRecurrence.yearly:
        return 'Yearly';
    }
  }
}

class Reminder {
  final String id;
  final String title;
  final String? notes;
  final DateTime? dueAt;
  final bool isDone;
  final bool isFavorite;
  final ReminderPriority priority;
  final ReminderCategory category;
  final ReminderRecurrence recurrence;
  final String? whatsappPhone;
  final String? whatsappMessage;
  final String? emailTo;
  final String? emailSubject;
  final String? emailBody;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Reminder({
    required this.id,
    required this.title,
    this.notes,
    this.dueAt,
    this.isDone = false,
    this.isFavorite = false,
    this.priority = ReminderPriority.normal,
    this.category = ReminderCategory.task,
    this.recurrence = ReminderRecurrence.none,
    this.whatsappPhone,
    this.whatsappMessage,
    this.emailTo,
    this.emailSubject,
    this.emailBody,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get hasWhatsApp =>
      (whatsappPhone?.isNotEmpty ?? false) &&
      (whatsappMessage?.isNotEmpty ?? false);

  bool get hasEmail =>
      (emailTo?.isNotEmpty ?? false) &&
      (emailSubject?.isNotEmpty ?? false) &&
      (emailBody?.isNotEmpty ?? false);

  Reminder copyWith({
    String? title,
    String? notes,
    DateTime? dueAt,
    bool clearDueAt = false,
    bool? isDone,
    bool? isFavorite,
    ReminderPriority? priority,
    ReminderCategory? category,
    ReminderRecurrence? recurrence,
    String? whatsappPhone,
    String? whatsappMessage,
    bool clearWhatsApp = false,
    String? emailTo,
    String? emailSubject,
    String? emailBody,
    bool clearEmail = false,
    DateTime? updatedAt,
  }) {
    return Reminder(
      id: id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
      isDone: isDone ?? this.isDone,
      isFavorite: isFavorite ?? this.isFavorite,
      priority: priority ?? this.priority,
      category: category ?? this.category,
      recurrence: recurrence ?? this.recurrence,
      whatsappPhone: clearWhatsApp ? null : (whatsappPhone ?? this.whatsappPhone),
      whatsappMessage:
          clearWhatsApp ? null : (whatsappMessage ?? this.whatsappMessage),
      emailTo: clearEmail ? null : (emailTo ?? this.emailTo),
      emailSubject: clearEmail ? null : (emailSubject ?? this.emailSubject),
      emailBody: clearEmail ? null : (emailBody ?? this.emailBody),
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'notes': notes,
        'dueAt': dueAt == null ? null : Timestamp.fromDate(dueAt!),
        'isDone': isDone,
        'isFavorite': isFavorite,
        'priority': priority.name,
        'category': category.name,
        'recurrence': recurrence.name,
        'whatsappPhone': whatsappPhone,
        'whatsappMessage': whatsappMessage,
        'emailTo': emailTo,
        'emailSubject': emailSubject,
        'emailBody': emailBody,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  factory Reminder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return Reminder(
      id: doc.id,
      title: (d['title'] as String?) ?? '',
      notes: d['notes'] as String?,
      dueAt: (d['dueAt'] as Timestamp?)?.toDate(),
      isDone: (d['isDone'] as bool?) ?? false,
      isFavorite: (d['isFavorite'] as bool?) ?? false,
      priority: ReminderPriority.values.firstWhere(
        (e) => e.name == d['priority'],
        orElse: () => ReminderPriority.normal,
      ),
      category: ReminderCategory.values.firstWhere(
        (e) => e.name == d['category'],
        orElse: () => ReminderCategory.task,
      ),
      recurrence: ReminderRecurrence.values.firstWhere(
        (e) => e.name == d['recurrence'],
        orElse: () => ReminderRecurrence.none,
      ),
      whatsappPhone: d['whatsappPhone'] as String?,
      whatsappMessage: d['whatsappMessage'] as String?,
      emailTo: d['emailTo'] as String?,
      emailSubject: d['emailSubject'] as String?,
      emailBody: d['emailBody'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
