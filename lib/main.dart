import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'app/dustk_app.dart';
import 'data/home_widget_background_refresh.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await HomeWidgetBackgroundRefresh.initialize();

  runApp(const DustkApp());
}
