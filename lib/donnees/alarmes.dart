import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// Alarmes Android des minuteurs, pour sonner même téléphone verrouillé.
/// Sans effet dans un navigateur, qui ne le permet pas.
class Alarmes {
  final _notifications = FlutterLocalNotificationsPlugin();
  Future<void>? _preparation;
  bool _demandee = false;

  /// Vrai quand Android sonnera à la place de l'appli : faux si les
  /// notifications sont refusées.
  bool enCharge = false;

  bool get disponibles => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static final _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'minuteurs',
      'Minuteurs de cuisine',
      channelDescription: "Sonne à la fin d'un minuteur",
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      sound: const RawResourceAndroidNotificationSound('minuteur'),
      visibility: NotificationVisibility.public,
      // FLAG_INSISTENT : la sonnerie se répète jusqu'à ce qu'on la touche
      additionalFlags: Int32List.fromList([4]),
      timeoutAfter: 120000,
    ),
  );

  Future<void> _preparer() => _preparation ??= _notifications.initialize(
        settings: const InitializationSettings(android: AndroidInitializationSettings('ic_minuteur')),
      );

  Future<void> _tenter(Future<void> Function() action) async {
    if (!disponibles) return;
    try {
      await _preparer();
      await action();
    } on Object catch (e) {
      debugPrint('Alarmes : $e'); // le minuteur reste visible dans l'appli
    }
  }

  /// Demandée au premier minuteur : on comprend alors à quoi elle sert.
  Future<void> demanderAutorisation() async {
    if (_demandee) return;
    _demandee = true;
    await _tenter(() async => _android?.requestNotificationsPermission());
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> programmer(List<({String texte, DateTime fin})> minuteurs) => _tenter(() async {
        enCharge = false;
        if (!(await _android?.areNotificationsEnabled() ?? false)) return;
        for (final (i, m) in minuteurs.indexed) {
          try {
            await _poser(i, m, AndroidScheduleMode.alarmClock);
          } on PlatformException {
            // Alarmes exactes refusées dans les réglages : à quelques minutes près
            await _poser(i, m, AndroidScheduleMode.inexactAllowWhileIdle);
          }
        }
        enCharge = true;
      });

  Future<void> _poser(int id, ({String texte, DateTime fin}) m, AndroidScheduleMode mode) =>
      _notifications.zonedSchedule(
        id: id,
        title: "C'est l'heure !",
        body: 'Minuteur de ${m.texte} terminé',
        scheduledDate: tz.TZDateTime.from(m.fin, tz.UTC),
        notificationDetails: _details,
        androidScheduleMode: mode,
      );

  Future<void> annulerTout() => _tenter(_notifications.cancelAll);
}
