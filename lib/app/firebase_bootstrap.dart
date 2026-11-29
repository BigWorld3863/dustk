import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

const useFirebaseEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');
const _localAppName = 'dustk-local';

FirebaseFirestore get applicationFirestore => useFirebaseEmulators
    ? FirebaseFirestore.instanceFor(app: Firebase.app(_localAppName))
    : FirebaseFirestore.instance;

Future<FirebaseApp> initializeFirebase() async {
  final appName = useFirebaseEmulators ? _localAppName : '[DEFAULT]';
  for (final app in Firebase.apps) {
    if (app.name == appName) return app;
  }

  final options = DefaultFirebaseOptions.currentPlatform;
  if (!useFirebaseEmulators) {
    return Firebase.initializeApp(options: options);
  }

  // A named app keeps Android's automatically initialized production app intact.
  final app = await Firebase.initializeApp(
    name: _localAppName,
    options: FirebaseOptions(
      apiKey: options.apiKey,
      appId: options.appId,
      messagingSenderId: options.messagingSenderId,
      projectId: 'demo-dustk',
      iosBundleId: options.iosBundleId,
    ),
  );
  const configuredHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
  final host = configuredHost.isNotEmpty
      ? configuredHost
      : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? '10.0.2.2'
      : '127.0.0.1';
  final firestore = FirebaseFirestore.instanceFor(app: app);
  firestore.settings = const Settings(persistenceEnabled: false);
  firestore.useFirestoreEmulator(host, 8080, automaticHostMapping: false);
  return app;
}
