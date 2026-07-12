import 'package:flutter/material.dart';

import 'app.dart';
import 'services/app_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final services = await AppServices.createDefault();
  runApp(CtsHydraulicCylinderInspectionApp(services: services));
}
