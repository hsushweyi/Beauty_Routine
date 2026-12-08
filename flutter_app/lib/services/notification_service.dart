import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/product_model.dart';

/// FR-4.2, FR-5.1, FR-5.2: Local Push Notifications၊
/// Morning/Night Daily Reminders၊ PAO 14-day Expiry Alerts နှင့်
/// Smart Snooze (15m, 30m, 1h) Service ဖြစ်သည်။
class NotificationService {
  static const int morningReminderId = 1001;
  static const int nightReminderId = 1002;
  static const int snoozeBaseId = 2000;
  static const int expiryBaseId = 3000;

  static const String actionSnooze15 = 'SNOOZE_15M';
  static const String actionSnooze30 = 'SNOOZE_30M';
  static const String actionSnooze60 = 'SNOOZE_60M';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const settings = InitializationSettings(android: androidInit, iOS: darwinInit);

      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: _onNotificationAction,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Notification init skipped: $e');
    }
  }

  /// FR-5.2: Notification Banner ပေါ်မှ Snooze 15m / 30m / 1h နှိပ်လျှင် ပြန်လည်နှိုးဆော်ပေးသည်။
  Future<void> _onNotificationAction(NotificationResponse response) async {
    final actionId = response.actionId;
    if (actionId == actionSnooze15) {
      await scheduleSnooze(const Duration(minutes: 15), title: 'Skincare Routine Snooze (၁၅ မိနစ်)');
    } else if (actionId == actionSnooze30) {
      await scheduleSnooze(const Duration(minutes: 30), title: 'Skincare Routine Snooze (မိနစ် ၃၀)');
    } else if (actionId == actionSnooze60) {
      await scheduleSnooze(const Duration(hours: 1), title: 'Skincare Routine Snooze (၁ နာရီ)');
    }
  }

  NotificationDetails _routineNotificationDetails() {
    const android = AndroidNotificationDetails(
      'skincare_routine_reminders',
      'Skincare Routine Reminders',
      channelDescription: 'နေ့စဉ် မနက်/ည Routine သတိပေးချက်များ',
      importance: Importance.high,
      priority: Priority.high,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(actionSnooze15, 'Snooze 15m', showsUserInterface: false),
        AndroidNotificationAction(actionSnooze30, 'Snooze 30m', showsUserInterface: false),
        AndroidNotificationAction(actionSnooze60, 'Snooze 1h', showsUserInterface: false),
      ],
    );
    const ios = DarwinNotificationDetails();
    return const NotificationDetails(android: android, iOS: ios);
  }

  /// FR-5.1: မနက်ပိုင်း သို့မဟုတ် ညပိုင်း Routine အတွက် နေ့စဉ်အချိန်မှန် Notification သတ်မှတ်သည်။
  Future<void> scheduleDailyRoutineReminder({
    required int id,
    required String timeHhMm,
    required String title,
    required String body,
  }) async {
    await initialize();
    final parts = timeHhMm.split(':');
    if (parts.length != 2) return;
    final hour = int.tryParse(parts[0]) ?? 8;
    final minute = int.tryParse(parts[1]) ?? 0;

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduled,
        _routineNotificationDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Schedule daily reminder error: $e');
    }
  }

  /// FR-5.2: Smart Snooze (၁၅ မိနစ် / မိနစ် ၃၀ / ၁ နာရီ နောက်ဆုတ်၍ ပြန်နှိုးဆော်ခြင်း)။
  Future<void> scheduleSnooze(
    Duration delay, {
    String title = 'Skincare Routine ပြန်စရန် အချိန်ရောက်ပါပြီ',
    String body = 'သင့်အသားအရေ ထိန်းသိမ်းမှု အဆင့်များကို စတင်လိုက်ပါ ✨',
  }) async {
    await initialize();
    final target = tz.TZDateTime.now(tz.local).add(delay);
    try {
      await _plugin.zonedSchedule(
        snoozeBaseId + delay.inMinutes,
        title,
        body,
        target,
        _routineNotificationDetails(),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Schedule snooze error: $e');
    }
  }

  /// FR-4.2: PAO သက်တမ်း မကုန်မီ ၁၄ ရက်အလိုတွင် Notification ကြိုတင်သတ်မှတ်သည်။
  Future<void> scheduleProductExpiryAlert(ProductModel product) async {
    await initialize();
    final expiry = product.expiryDate;
    if (expiry == null) return;

    final alertDate = expiry.subtract(const Duration(days: 14));
    final now = DateTime.now().toUtc();
    if (alertDate.isBefore(now)) return;

    final tzTarget = tz.TZDateTime.from(alertDate, tz.local);
    final notifId = expiryBaseId + (product.clientId.hashCode.abs() % 500);

    try {
      await _plugin.zonedSchedule(
        notifId,
        'ပစ္စည်းသက်တမ်း ကုန်ဆုံးခါနီး သတိပေးချက်',
        '${product.brand} ${product.name} သည် ၁၄ ရက်အတွင်း PAO သက်တမ်းကုန်ဆုံးပါမည်။',
        tzTarget,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'product_pao_expiry',
            'Product PAO Expiry Alerts',
            channelDescription: 'အလှကုန်ပစ္စည်း PAO သက်တမ်း သတိပေးချက်များ',
            importance: Importance.defaultImportance,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Schedule expiry alert error: $e');
    }
  }

  Future<void> cancelReminder(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (_) {}
  }
}
