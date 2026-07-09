import 'package:flutter/material.dart';

class SorteosScreen extends StatelessWidget { // Cambia por SorteosScreen o ProfileScreen
  const SorteosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Sorteos")),
      body: const Center(child: Text("Aquí verás los sorteos pronto...")),
    );
  }
}