import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:recall/core/localization/app_localizations.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Schedules on-device study reminders. No study data leaves the device.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static const _channel = AndroidNotificationChannel(
    'study_reminders_v2',
    'Pengingat belajar',
    description: 'Pengingat review flashcard Recall',
    importance: Importance.high,
    playSound: true,
    sound: RawResourceAndroidNotificationSound('pengingat_review'),
  );

  Future<void> initialize() async {
    tz.initializeTimeZones();
    _configureLocalTimezone();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: android));
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
  }

  void _configureLocalTimezone() {
    try {
      final offset = DateTime.now().timeZoneOffset;
      final offsetHours = offset.inHours;
      String? matchedName;
      if (offsetHours == 7 && offset.inMinutes == 420) {
        matchedName = 'Asia/Jakarta';
      } else if (offsetHours == 8 && offset.inMinutes == 480) {
        matchedName = 'Asia/Makassar';
      } else if (offsetHours == 9 && offset.inMinutes == 540) {
        matchedName = 'Asia/Jayapura';
      }

      if (matchedName != null) {
        tz.setLocalLocation(tz.getLocation(matchedName));
        return;
      }

      final nowMillis = DateTime.now().millisecondsSinceEpoch;
      for (final location in tz.timeZoneDatabase.locations.values) {
        if (location.timeZone(nowMillis).offset == offset.inMilliseconds) {
          tz.setLocalLocation(location);
          return;
        }
      }

      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {}
  }

  Future<bool> requestPermission() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission() ??
      true;

  Future<void> scheduleDaily({
    required int hour,
    required int minute,
    String languageCode = 'id',
  }) async {
    final l10n = AppLocalizations.forCode(languageCode);
    await _plugin.zonedSchedule(
      101,
      l10n.tr('sp_notif_daily_title'),
      l10n.tr('sp_notif_daily_body'),
      _nextInstance(hour, minute),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'study_reminders_v2',
          l10n.tr('sp_notif_channel_name'),
          channelDescription: l10n.tr('sp_notif_channel_desc'),
          icon: '@mipmap/ic_launcher',
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('pengingat_review'),
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Trigger an instant test notification to verify the notification system is working.
  Future<void> showTestNotification({String languageCode = 'id'}) async {
    final l10n = AppLocalizations.forCode(languageCode);
    final android = AndroidNotificationDetails(
      'study_reminders_v2',
      l10n.tr('sp_notif_channel_name'),
      channelDescription: l10n.tr('sp_notif_channel_desc'),
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('pengingat_review'),
    );
    await _plugin.show(
      999,
      l10n.tr('sp_notif_test_title'),
      l10n.tr('sp_notif_test_body'),
      NotificationDetails(android: android),
    );
  }

  /// Sends an immediate notification for Weekly League events (opened / announced).
  Future<void> showLeagueNotification({
    required String title,
    required String body,
    String languageCode = 'id',
  }) async {
    try {
      final l10n = AppLocalizations.forCode(languageCode);
      final android = AndroidNotificationDetails(
        'study_reminders_v2',
        l10n.tr('sp_notif_channel_name'),
        channelDescription: l10n.tr('sp_notif_channel_desc'),
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        playSound: true,
        sound: const RawResourceAndroidNotificationSound('pengingat_review'),
      );
      await _plugin.show(
        777,
        title,
        body,
        NotificationDetails(android: android),
      );
    } catch (_) {
      // Safe no-op in tests or unsupported desktop platforms.
    }
  }

  Future<void> cancelDaily() => _plugin.cancel(101);

  tz.TZDateTime _nextInstance(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
