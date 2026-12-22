import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class MealReminderConfig {
  final int id;
  final String key;
  final String title;
  final String body;
  final IconData icon;
  final int defaultHour;
  final int defaultMinute;

  const MealReminderConfig({
    required this.id,
    required this.key,
    required this.title,
    required this.body,
    required this.icon,
    required this.defaultHour,
    required this.defaultMinute,
  });
}

class MealReminderState {
  final bool enabled;
  final TimeOfDay time;

  const MealReminderState({required this.enabled, required this.time});
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'caloritrack_reminders';
  static const String _channelName = 'CaloriTrack Hatırlatıcılar';
  static const String _channelDesc =
      'Günlük öğün, kalori hedefi ve su hatırlatma bildirimleri';
  static const String _mealLoggedKey = 'notif_meal_logged_enabled';

  static const List<MealReminderConfig> reminders = [
    MealReminderConfig(
      id: 101,
      key: 'breakfast',
      title: 'Kahvaltı Zamanı 🍳',
      body: 'Güne enerjik başlamak için kahvaltını CaloriTrack’e kaydetmeyi unutma!',
      icon: Icons.free_breakfast_outlined,
      defaultHour: 9,
      defaultMinute: 0,
    ),
    MealReminderConfig(
      id: 102,
      key: 'lunch',
      title: 'Öğle Yemeği Hatırlatıcısı 🥗',
      body: 'Öğle öğününü ekleyerek günlük kalori ve makro dengeni takip et.',
      icon: Icons.lunch_dining_outlined,
      defaultHour: 13,
      defaultMinute: 0,
    ),
    MealReminderConfig(
      id: 103,
      key: 'snack',
      title: 'Su & Ara Öğün Zamanı 💧',
      body: 'Bir bardak su içmeyi ve ara öğününü kaydetmeyi unutma!',
      icon: Icons.water_drop_outlined,
      defaultHour: 16,
      defaultMinute: 0,
    ),
    MealReminderConfig(
      id: 104,
      key: 'dinner',
      title: 'Akşam Yemeği & Günlük Özet 🍽️',
      body: 'Akşam öğününü ekle ve günlük kalori hedefini kontrol et.',
      icon: Icons.dinner_dining_outlined,
      defaultHour: 19,
      defaultMinute: 0,
    ),
  ];

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  bool get isSupported {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  Future<void> initialize() async {
    if (_initialized || !isSupported) return;

    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    } catch (_) {
      // Varsayılan yerel saat dilimi kullanılacak
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  Future<bool> requestPermission() async {
    if (!isSupported) return false;
    await initialize();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidImpl?.requestNotificationsPermission();
      return granted ?? true;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await iosImpl?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    if (defaultTargetPlatform == TargetPlatform.macOS) {
      final macImpl = _plugin.resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin>();
      final granted = await macImpl?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    }

    return false;
  }

  NotificationDetails _details() {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDesc,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return const NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  Future<void> showInstantNotification({
    required String title,
    required String body,
    int id = 999,
  }) async {
    if (!isSupported) return;
    await initialize();
    await _plugin.show(id, title, body, _details());
  }

  Future<void> notifyMealAdded({
    required String foodName,
    required String mealType,
    required double calories,
  }) async {
    if (!isSupported) return;
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_mealLoggedKey) ?? true;
    if (!enabled) return;

    await showInstantNotification(
      id: DateTime.now().millisecondsSinceEpoch % 100000,
      title: '$mealType Kaydedildi ✅',
      body: '$foodName (${calories.round()} kcal) günlük günlüğüne eklendi.',
    );
  }

  Future<bool> getMealAddedNotificationEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_mealLoggedKey) ?? true;
  }

  Future<void> setMealAddedNotificationEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_mealLoggedKey, enabled);
  }

  Future<MealReminderState> getReminderState(MealReminderConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('notif_${config.key}_enabled') ?? false;
    final hour = prefs.getInt('notif_${config.key}_hour') ?? config.defaultHour;
    final minute =
        prefs.getInt('notif_${config.key}_minute') ?? config.defaultMinute;
    return MealReminderState(
      enabled: enabled,
      time: TimeOfDay(hour: hour, minute: minute),
    );
  }

  Future<void> saveAndApplyReminder(
    MealReminderConfig config, {
    required bool enabled,
    required TimeOfDay time,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_${config.key}_enabled', enabled);
    await prefs.setInt('notif_${config.key}_hour', time.hour);
    await prefs.setInt('notif_${config.key}_minute', time.minute);

    if (!isSupported) return;
    await initialize();

    if (!enabled) {
      await _plugin.cancel(config.id);
      return;
    }

    final scheduledDate = _nextInstanceOfTime(time.hour, time.minute);
    await _plugin.zonedSchedule(
      config.id,
      config.title,
      config.body,
      scheduledDate,
      _details(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
