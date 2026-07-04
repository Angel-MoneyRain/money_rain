import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/home_screen.dart'; // Asegúrate de que este sea el nombre correcto de tu archivo

void main() async {
  // Inicialización de Firebase
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(); 
  
  // Ejecutamos tu aplicación principal
  runApp(const MoneyRainApp());
}

class MoneyRainApp extends StatelessWidget {
  const MoneyRainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MoneyRain',
      home: const HomeScreen(), // Aquí debe ir el nombre de la clase de tu pantalla principal
    );
  }
}