import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'chat/chat_backend.dart';
import 'chat/chat_view_model.dart';
import 'chat/cost_meter.dart';
import 'chat/fake_backend.dart';
import 'chat/gemini_backend.dart';
import 'firebase_options.dart'; // flutterfire configure (as in Lab 5) - not in git
import 'screens/chat_screen.dart';
import 'tools/course_tool.dart';

/// Given. Uses Gemini if Firebase starts; otherwise the offline mock (the Project Brief's fallback).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final catalog = [
    for (final c in jsonDecode(await rootBundle.loadString('assets/courses.json')) as List)
      Course.fromJson(c as Map<String, dynamic>),
  ];
  ChatBackend backend;
  var offline = false;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    backend = GeminiBackend();
  } catch (_) {
    backend = FakeBackend.demo();
    offline = true;
  }
  runApp(ChangeNotifierProvider(
    create: (_) => ChatViewModel(
      backend: backend,
      // Example paid prices (US$ per 1M tokens) - check the current Gemini price list.
      meter: CostMeter(usdPerMillionInput: 0.30, usdPerMillionOutput: 2.50),
      tools: {'find_course': (args) => findCourse(args, catalog)},
    ),
    child: MaterialApp(
      title: 'Study Buddy',
      theme: ThemeData(colorSchemeSeed: Colors.orange),
      home: ChatScreen(offlineDemo: offline),
    ),
  ));
}
