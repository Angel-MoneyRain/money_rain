import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:money_rain/services/services/notification_service.dart';

class AjustesNotificacionesScreen extends StatefulWidget {
  const AjustesNotificacionesScreen({super.key});

  @override
  State<AjustesNotificacionesScreen> createState() => _AjustesNotificacionesScreenState();
}

class _AjustesNotificacionesScreenState extends State<AjustesNotificacionesScreen> {
  TimeOfDay selectedTime = TimeOfDay.now();

  Future<void> _pickTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: selectedTime,
    );
    if (picked != null && picked != selectedTime) {
      setState(() => selectedTime = picked);

      // Guardamos la hora en Firebase
      final userId = FirebaseAuth.instance.currentUser!.uid;
      await FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
        'horaRecordatorio': '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
      });

    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Ajustes de Notificación")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Hora para tus recordatorios diarios:"),
            Text("${selectedTime.format(context)}", style: const TextStyle(fontSize: 32)),
            ElevatedButton(
              onPressed: () => _pickTime(context),
              child: const Text("Cambiar hora"),
            ),
          ],
        ),
      ),
    );
  }
}