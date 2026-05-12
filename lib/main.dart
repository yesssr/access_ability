// Tujuan: Bootstrap dependency inti aplikasi, termasuk env, locale formatter tanggal, Firebase dasar, auth state, lalu menjalankan app.
// Caller: Entry point runtime Flutter.
// Dependensi: flutter_dotenv, intl/date_symbol_data_local, firebase_core, firebase_messaging, Riverpod authProvider, App root widget.
// Main Functions: main, firebaseMessagingBackgroundHandler.
// Side Effects: Load file .env, inisialisasi locale tanggal Indonesia, restore auth session, dan menjalankan widget tree.

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'providers/auth_provider.dart';

Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await initializeDateFormatting('id_ID');
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  final container = ProviderContainer();
  await container.read(authProvider.notifier).initialize();

  runApp(UncontrolledProviderScope(container: container, child: const App()));
}
