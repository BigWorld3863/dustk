import 'package:flutter/material.dart';
import 'app/firebase_bootstrap.dart';

import 'app/dustk_app.dart';
import 'data/home_widget_background_refresh.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeFirebase();
  await HomeWidgetBackgroundRefresh.initialize();

  runApp(const DustkApp());
}
