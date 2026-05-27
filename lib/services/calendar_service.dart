import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;

/// Talks to the device's built-in calendar(s) — Google, Samsung, Outlook,
/// whichever the user has connected on their phone. No OAuth required;
/// just runtime calendar permission.
class CalendarService extends ChangeNotifier {
  CalendarService();

  final DeviceCalendarPlugin _plugin = DeviceCalendarPlugin();

  List<Calendar> _calendars = const [];
  Calendar? _defaultCalendar;
  bool _hasPermission = false;
  bool _busy = false;
  String? _lastError;

  bool get hasPermission => _hasPermission;
  bool get isBusy => _busy;
  String? get lastError => _lastError;
  List<Calendar> get calendars => _calendars;
  Calendar? get defaultCalendar => _defaultCalendar;
  bool get isReady => _hasPermission && _calendars.isNotEmpty;

  Future<void> init() async {
    await _checkPermission();
    if (_hasPermission) {
      await _loadCalendars();
    }
  }

  Future<void> _checkPermission() async {
    try {
      final result = await _plugin.hasPermissions();
      _hasPermission = result.data == true;
    } catch (e) {
      _lastError = '$e';
      _hasPermission = false;
    }
    notifyListeners();
  }

  Future<bool> requestPermission() async {
    _busy = true;
    notifyListeners();
    try {
      final result = await _plugin.requestPermissions();
      _hasPermission = result.data == true;
      if (_hasPermission) {
        await _loadCalendars();
      }
      return _hasPermission;
    } catch (e) {
      _lastError = '$e';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> _loadCalendars() async {
    try {
      final result = await _plugin.retrieveCalendars();
      _calendars = result.data?.toList() ?? const [];
      _defaultCalendar = _calendars.isEmpty
          ? null
          : _calendars.firstWhere(
              (c) => c.isDefault ?? false,
              orElse: () => _calendars.first,
            );
    } catch (e) {
      _lastError = '$e';
    }
    notifyListeners();
  }

  /// All events from every calendar between [from] and [to].
  Future<List<Event>> listEvents({
    required DateTime from,
    required DateTime to,
  }) async {
    if (!_hasPermission || _calendars.isEmpty) return const [];
    final params = RetrieveEventsParams(startDate: from, endDate: to);
    final all = <Event>[];
    for (final cal in _calendars) {
      if (cal.id == null) continue;
      try {
        final result = await _plugin.retrieveEvents(cal.id, params);
        if (result.data != null) all.addAll(result.data!);
      } catch (e) {
        debugPrint('Failed to retrieve events for ${cal.name}: $e');
      }
    }
    all.sort((a, b) {
      final aStart = a.start?.millisecondsSinceEpoch ?? 0;
      final bStart = b.start?.millisecondsSinceEpoch ?? 0;
      return aStart.compareTo(bStart);
    });
    return all;
  }

  /// Creates an event on the default calendar. Returns the event id.
  Future<String?> createEvent({
    required String title,
    String? description,
    required DateTime start,
    required Duration duration,
  }) async {
    final cal = _defaultCalendar;
    if (cal?.id == null) return null;
    final event = Event(
      cal!.id,
      title: title,
      description: description,
      start: tz.TZDateTime.from(start, tz.local),
      end: tz.TZDateTime.from(start.add(duration), tz.local),
    );
    try {
      final result = await _plugin.createOrUpdateEvent(event);
      if (result?.isSuccess == true) {
        return result?.data;
      }
      _lastError = result?.errors.map((e) => e.errorMessage).join('; ');
      notifyListeners();
      return null;
    } catch (e) {
      _lastError = '$e';
      notifyListeners();
      return null;
    }
  }
}
