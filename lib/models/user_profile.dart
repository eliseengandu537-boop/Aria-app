import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  final String name;
  final String role;
  final String wakeUpTime;
  final String bedTime;
  final List<String> goals;
  final List<String> habits;
  final String tone;
  final bool onboardingComplete;

  const UserProfile({
    this.name = '',
    this.role = '',
    this.wakeUpTime = '',
    this.bedTime = '',
    this.goals = const [],
    this.habits = const [],
    this.tone = 'friendly',
    this.onboardingComplete = false,
  });

  UserProfile copyWith({
    String? name,
    String? role,
    String? wakeUpTime,
    String? bedTime,
    List<String>? goals,
    List<String>? habits,
    String? tone,
    bool? onboardingComplete,
  }) {
    return UserProfile(
      name: name ?? this.name,
      role: role ?? this.role,
      wakeUpTime: wakeUpTime ?? this.wakeUpTime,
      bedTime: bedTime ?? this.bedTime,
      goals: goals ?? this.goals,
      habits: habits ?? this.habits,
      tone: tone ?? this.tone,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'role': role,
        'wakeUpTime': wakeUpTime,
        'bedTime': bedTime,
        'goals': goals,
        'habits': habits,
        'tone': tone,
        'onboardingComplete': onboardingComplete,
      };

  factory UserProfile.fromMap(Map<String, dynamic> d) {
    return UserProfile(
      name: (d['name'] as String?) ?? '',
      role: (d['role'] as String?) ?? '',
      wakeUpTime: (d['wakeUpTime'] as String?) ?? '',
      bedTime: (d['bedTime'] as String?) ?? '',
      goals: ((d['goals'] as List?) ?? const []).map((e) => e.toString()).toList(),
      habits: ((d['habits'] as List?) ?? const []).map((e) => e.toString()).toList(),
      tone: (d['tone'] as String?) ?? 'friendly',
      onboardingComplete: (d['onboardingComplete'] as bool?) ?? false,
    );
  }

  /// Short summary fed to the AI as system context.
  String toContextString() {
    final buf = StringBuffer();
    if (name.isNotEmpty) buf.writeln('User\'s name: $name');
    if (role.isNotEmpty) buf.writeln('What they do: $role');
    if (wakeUpTime.isNotEmpty) buf.writeln('Wakes up around: $wakeUpTime');
    if (bedTime.isNotEmpty) buf.writeln('Goes to bed around: $bedTime');
    if (goals.isNotEmpty) buf.writeln('Goals: ${goals.join(", ")}');
    if (habits.isNotEmpty) buf.writeln('Habits they want to track: ${habits.join(", ")}');
    buf.writeln('Preferred tone: $tone');
    return buf.toString();
  }
}

/// Service that handles loading/saving the user profile in Firestore.
class UserProfileService {
  UserProfileService(this._uid);
  final String _uid;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _doc =>
      _db.collection('users').doc(_uid);

  Stream<UserProfile> watch() {
    return _doc.snapshots().map((snap) {
      final data = snap.data();
      if (data == null) return const UserProfile();
      final profile = data['profile'] as Map<String, dynamic>?;
      if (profile == null) return const UserProfile();
      return UserProfile.fromMap(profile);
    });
  }

  Future<UserProfile> get() async {
    final snap = await _doc.get();
    final data = snap.data();
    if (data == null) return const UserProfile();
    final profile = data['profile'] as Map<String, dynamic>?;
    if (profile == null) return const UserProfile();
    return UserProfile.fromMap(profile);
  }

  Future<void> save(UserProfile profile) async {
    await _doc.set(
      {
        'profile': profile.toMap(),
        'profileUpdatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
