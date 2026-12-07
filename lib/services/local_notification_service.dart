import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final LocalNotificationService instance = LocalNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  Future<bool?>? _initialization;

  Future<bool?> _initialize() {
    return _initialization ??= _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
  }

  Future<bool> showLowStock({
    required int productId,
    required String productName,
    required int quantity,
  }) async {
    await _initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final permissionGranted =
        await android?.requestNotificationsPermission() ?? true;
    if (!permissionGranted) {
      return false;
    }

    await _plugin.show(
      productId,
      'Low stock alert',
      quantity == 0
          ? '$productName is out of stock'
          : '$productName has only $quantity remaining',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'low_stock_alerts',
          'Low stock alerts',
          channelDescription: 'Alerts when stock falls below the low-stock level',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
    return true;
  }
}
