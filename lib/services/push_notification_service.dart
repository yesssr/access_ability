// Tujuan: Mengelola Firebase Cloud Messaging di mobile Android, registrasi token perangkat ke backend, dan sinkronisasi tap notification ke route aplikasi.
// Caller: App bootstrap dan auth lifecycle saat user login/logout.
// Dependensi: firebase_core, firebase_messaging, flutter_local_notifications, ApiClient, AppSecureStorage.
// Main Functions: initialize, registerCurrentDevice, unregisterCurrentUserDevices, notificationTapStream.
// Side Effects: Menginisialisasi Firebase, meminta permission notifikasi Android 13+, register/unregister device token ke backend, menampilkan local notification saat pesan masuk foreground, dan menyalurkan payload tap notification ke layer UI.

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../storage/secure_storage.dart';
import 'api_client.dart';

class PushNotificationService {
  PushNotificationService(this._apiClient, this._secureStorage);

  final ApiClient _apiClient;
  final AppSecureStorage _secureStorage;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _notificationTapController =
      StreamController<String>.broadcast();

  Stream<String> get notificationTapStream => _notificationTapController.stream;

  bool _initialized = false;
  bool _notificationsReady = false;
  String? _lastRegisteredFcmToken;
  String? _pendingInitialRoute;
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;
  StreamSubscription<RemoteMessage>? _openedMessageSubscription;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }

    await _ensureLocalNotificationsReady();

    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    _foregroundMessageSubscription ??=
        FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    _openedMessageSubscription ??=
        FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final route = _resolveRouteFromMessage(message);
      if (route != null && route.isNotEmpty) {
        _notificationTapController.add(route);
      }
    });

    _tokenRefreshSubscription ??=
        FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
      final hasAuthToken = await _secureStorage.getToken();
      if (hasAuthToken == null || hasAuthToken.isEmpty) {
        return;
      }
      await _registerDeviceToken(token);
    });

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      final route = _resolveRouteFromMessage(initialMessage);
      if (route != null && route.isNotEmpty) {
        _pendingInitialRoute = route;
      }
    }

    _initialized = true;
  }

  Future<void> registerCurrentDevice() async {
    await initialize();

    final authToken = await _secureStorage.getToken();
    if (authToken == null || authToken.isEmpty) {
      return;
    }

    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) {
      return;
    }

    if (_lastRegisteredFcmToken == token) {
      return;
    }

    await _registerDeviceToken(token);
  }

  Future<void> unregisterCurrentUserDevices() async {
    await initialize();

    final authToken = await _secureStorage.getToken();
    if (authToken == null || authToken.isEmpty) {
      return;
    }

    try {
      await _apiClient.dio.post('/api/v1/devices/unregister-all');
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[PushNotificationService] unregister failed: $error');
      }
    } finally {
      _lastRegisteredFcmToken = null;
    }
  }

  String? consumePendingInitialRoute() {
    final route = _pendingInitialRoute;
    _pendingInitialRoute = null;
    return route;
  }

  Future<void> dispose() async {
    await _tokenRefreshSubscription?.cancel();
    await _foregroundMessageSubscription?.cancel();
    await _openedMessageSubscription?.cancel();
    await _notificationTapController.close();
  }

  Future<void> _ensureLocalNotificationsReady() async {
    if (_notificationsReady) {
      return;
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initializationSettings = InitializationSettings(
      android: androidSettings,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload?.trim();
        if (payload != null && payload.isNotEmpty) {
          _notificationTapController.add(payload);
        }
      },
    );

    const channel = AndroidNotificationChannel(
      'access_ability_notifications',
      'Access Ability Notifications',
      description: 'Notifikasi booking, verifikasi, dan aktivitas akun.',
      importance: Importance.high,
    );

    final androidImplementation = _localNotifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImplementation?.createNotificationChannel(channel);

    _notificationsReady = true;
  }

  Future<void> _registerDeviceToken(String token) async {
    await _apiClient.dio.post(
      '/api/v1/devices/register',
      data: {
        'platform': 'android',
        'token': token,
        'metadata': {
          'source': 'flutter',
          'platform': 'android',
        },
      },
    );
    _lastRegisteredFcmToken = token;
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null && message.data.isEmpty) {
      return;
    }

    final title = notification?.title ?? 'Access Ability';
    final body = notification?.body ?? '';
    final route = _resolveRouteFromMessage(message);

    await _localNotifications.show(
      message.hashCode,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'access_ability_notifications',
          'Access Ability Notifications',
          channelDescription:
              'Notifikasi booking, verifikasi, dan aktivitas akun.',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: route,
    );
  }

  String? _resolveRouteFromMessage(RemoteMessage message) {
    final data = message.data;
    final type = data['type']?.toString().trim() ?? '';
    final bookingId = data['booking_id']?.toString().trim() ?? '';
    final route = data['route']?.toString().trim() ?? data['url']?.toString().trim();

    if (route != null && route.isNotEmpty) {
      return _normalizeRoute(
        route: route,
        bookingId: bookingId,
        type: type,
      );
    }

    if (bookingId.isNotEmpty) {
      if (type == 'booking_created') {
        return '/dashboard/provider';
      }

      if (type == 'booking_submitted' ||
          type == 'booking_accepted' ||
          type == 'booking_completed' ||
          type == 'booking_cancelled') {
        return '/bookings/$bookingId';
      }
    }

    if (type == 'provider_verification_approved') {
      return '/dashboard/provider';
    }

    if (type == 'verification_approved' || type == 'verification_rejected') {
      return '/provider/profile';
    }

    return null;
  }

  String _normalizeRoute({
    required String route,
    required String bookingId,
    required String type,
  }) {
    final normalized = route.trim();

    if (normalized.startsWith('http')) {
      return '/';
    }

    if (normalized.startsWith('/dashboard/user/booking/')) {
      final parsed = Uri.tryParse(normalized);
      final segments = parsed?.pathSegments ?? const [];
      final extractedId = segments.isNotEmpty ? segments.last : bookingId;
      return extractedId.isEmpty ? '/bookings' : '/bookings/$extractedId';
    }

    if (normalized == '/dashboard/user/bookings') {
      return '/bookings';
    }

    if (normalized == '/dashboard/provider/profil' ||
        normalized == '/dashboard/provider/profile') {
      return '/provider/profile';
    }

    if (normalized == '/dashboard/provider/permintaan-booking' ||
        normalized == '/dashboard/provider/bookings') {
      return '/dashboard/provider';
    }

    if (normalized == '/dashboard/user') {
      return '/dashboard/user';
    }

    if (normalized == '/dashboard/provider') {
      return '/dashboard/provider';
    }

    if (normalized.startsWith('/bookings/')) {
      return normalized;
    }

    if (bookingId.isNotEmpty &&
        (type == 'booking_submitted' ||
            type == 'booking_accepted' ||
            type == 'booking_completed' ||
            type == 'booking_cancelled')) {
      return '/bookings/$bookingId';
    }

    return normalized;
  }
}