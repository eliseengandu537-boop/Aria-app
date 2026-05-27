import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.existing});

  /// If editing the profile from settings, pass the existing profile here.
  final UserProfile? existing;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  final _nameCtrl = TextEditingController();
  final _roleCtrl = TextEditingController();
  final _wakeCtrl = TextEditingController();
  final _bedCtrl = TextEditingController();
  final _goalsCtrl = TextEditingController();
  final _habitsCtrl = TextEditingController();
  String _tone = 'friendly';

  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _nameCtrl.text = e.name;
      _roleCtrl.text = e.role;
      _wakeCtrl.text = e.wakeUpTime;
      _bedCtrl.text = e.bedTime;
      _goalsCtrl.text = e.goals.join(', ');
      _habitsCtrl.text = e.habits.join(', ');
      _tone = e.tone;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _wakeCtrl.dispose();
    _bedCtrl.dispose();
    _goalsCtrl.dispose();
    _habitsCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _save();
    }
  }

  void _back() {
    if (_page > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final uid = context.read<AuthService>().user!.uid;
    final svc = UserProfileService(uid);
    final profile = UserProfile(
      name: _nameCtrl.text.trim(),
      role: _roleCtrl.text.trim(),
      wakeUpTime: _wakeCtrl.text.trim(),
      bedTime: _bedCtrl.text.trim(),
      goals: _splitList(_goalsCtrl.text),
      habits: _splitList(_habitsCtrl.text),
      tone: _tone,
      onboardingComplete: true,
    );
    await svc.save(profile);
    if (!mounted) return;
    if (_isEdit) {
      Navigator.pop(context);
    }
    // For first-launch onboarding, the auth gate will route us forward.
  }

  List<String> _splitList(String text) {
    return text
        .split(RegExp(r'[,\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static const int _totalPages = 5;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: _isEdit ? AppBar(title: const Text('Edit profile')) : null,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: LinearProgressIndicator(
                value: (_page + 1) / _totalPages,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _Step(
                    emoji: '👋',
                    title: "Hi! What should I call you?",
                    hint: "Your first name is fine.",
                    child: TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Luke',
                      ),
                    ),
                  ),
                  _Step(
                    emoji: '💼',
                    title: "What do you do?",
                    hint: "Your job, studies, or main focus — helps me suggest relevant tasks.",
                    child: TextField(
                      controller: _roleCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Software developer, student, parent',
                      ),
                    ),
                  ),
                  _Step(
                    emoji: '⏰',
                    title: "What's your schedule?",
                    hint: "Lets me plan around your day.",
                    child: Column(
                      children: [
                        TextField(
                          controller: _wakeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Wake up time',
                            hintText: 'e.g. 06:30',
                            prefixIcon: Icon(Icons.wb_sunny_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _bedCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Bedtime',
                            hintText: 'e.g. 22:30',
                            prefixIcon: Icon(Icons.bedtime_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Step(
                    emoji: '🎯',
                    title: "What are you working on?",
                    hint: "List 2-3 goals separated by commas. I'll keep them in mind.",
                    child: TextField(
                      controller: _goalsCtrl,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Launch my app, learn Spanish, exercise more',
                      ),
                    ),
                  ),
                  _Step(
                    emoji: '🔁',
                    title: "Any daily habits to track?",
                    hint: "Optional. Things like 'drink water', 'read 30 min'.",
                    child: Column(
                      children: [
                        TextField(
                          controller: _habitsCtrl,
                          maxLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            hintText: 'Comma-separated (optional)',
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'How should I talk to you?',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final t in const [
                              'friendly',
                              'direct',
                              'playful',
                              'professional',
                            ])
                              ChoiceChip(
                                label: Text(t),
                                selected: _tone == t,
                                onSelected: (_) => setState(() => _tone = t),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  if (_page > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : _back,
                        child: const Text('Back'),
                      ),
                    ),
                  if (_page > 0) const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: _saving ? null : _next,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_page == _totalPages - 1
                              ? (_isEdit ? 'Save' : 'Finish')
                              : 'Next'),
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

class _Step extends StatelessWidget {
  const _Step({
    required this.emoji,
    required this.title,
    required this.hint,
    required this.child,
  });

  final String emoji;
  final String title;
  final String hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            hint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          child,
        ],
      ),
    );
  }
}
