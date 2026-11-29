import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dustk/app/firebase_bootstrap.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/firebase_test_plugins.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  if (useFirebaseEmulators) registerFirebaseTestPlugins();
  test(
    'local Firebase app reads fixtures and denies client writes',
    () async {
      final app = await initializeFirebase().timeout(
        const Duration(seconds: 30),
        onTimeout: () =>
            throw StateError('Firebase plugin initialization timed out'),
      );
      expect(app.name, 'dustk-local');
      expect(app.options.projectId, 'demo-dustk');
      final document = applicationFirestore
          .collection('airQualityLatest')
          .doc('dev-seoul');
      final snapshot = await document
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 20));
      expect(snapshot.data()?['stationName'], 'LOCAL DEVELOPMENT STATION');
      await expectLater(
        document.set({'stationName': 'client mutation'}),
        throwsA(
          isA<FirebaseException>().having(
            (error) => error.code,
            'code',
            'permission-denied',
          ),
        ),
      );
      await app.delete();
    },
    skip: !useFirebaseEmulators,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
