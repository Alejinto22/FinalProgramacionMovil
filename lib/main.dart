import 'package:flutter/material.dart';
import 'package:flutter_application_1/TemperaturePage.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Temperatura App',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const TemperaturePage() // pantalla importada
    );
  }
}
