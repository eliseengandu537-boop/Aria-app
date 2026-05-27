import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../models/reminder.dart';

class FirestoreService {
  FirestoreService(this._uid);

  final String _uid;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _uuid = Uuid();

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('users').doc(_uid).collection('reminders');

  Stream<List<Reminder>> watchAll() {
    return _col.orderBy('createdAt', descending: true).snapshots().map(
          (snap) => snap.docs.map(Reminder.fromDoc).toList(),
        );
  }

  Future<int> count() async {
    final agg = await _col.count().get();
    return agg.count ?? 0;
  }

  Future<Reminder> create({
    required String title,
    String? notes,
    DateTime? dueAt,
    ReminderPriority priority = ReminderPriority.normal,
    ReminderCategory category = ReminderCategory.task,
    ReminderRecurrence recurrence = ReminderRecurrence.none,
    String? whatsappPhone,
    String? whatsappMessage,
    String? emailTo,
    String? emailSubject,
    String? emailBody,
    bool isFavorite = false,
  }) async {
    final now = DateTime.now();
    final reminder = Reminder(
      id: _uuid.v4(),
      title: title,
      notes: notes,
      dueAt: dueAt,
      isDone: false,
      isFavorite: isFavorite,
      priority: priority,
      category: category,
      recurrence: recurrence,
      whatsappPhone: whatsappPhone,
      whatsappMessage: whatsappMessage,
      emailTo: emailTo,
      emailSubject: emailSubject,
      emailBody: emailBody,
      createdAt: now,
      updatedAt: now,
    );
    await _col.doc(reminder.id).set(reminder.toMap());
    return reminder;
  }

  Future<void> update(Reminder reminder) async {
    await _col.doc(reminder.id).set(reminder.toMap());
  }

  Future<void> toggleDone(Reminder reminder) async {
    await _col.doc(reminder.id).update({
      'isDone': !reminder.isDone,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> toggleFavorite(Reminder reminder) async {
    await _col.doc(reminder.id).update({
      'isFavorite': !reminder.isFavorite,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }
}
