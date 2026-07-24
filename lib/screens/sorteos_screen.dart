import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:money_rain/services/ads_service.dart';


class SorteosScreen extends StatelessWidget {
  const SorteosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (userId.isEmpty) return const Scaffold(body: Center(child: Text("No autenticado")));

    return Scaffold(
      appBar: AppBar(title: const Text("Sorteos")),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('usuarios').doc(userId).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          var userDoc = snapshot.data?.data() as Map<String, dynamic>? ?? {};
          Timestamp? ultimoClick = userDoc['ultimoClickSorteo'] as Timestamp?;
          DateTime fechaUltimoClick = ultimoClick?.toDate() ?? DateTime(2000);
          DateTime hoy = DateTime.now();
          bool yaVioHoy = (fechaUltimoClick.year == hoy.year && 
                          fechaUltimoClick.month == hoy.month && 
                          fechaUltimoClick.day == hoy.day);

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // 1. Lógica de reinicio semanal (invisible)
                Builder(builder: (context) {
                  DateTime hoy = DateTime.now();
                  if (hoy.weekday == DateTime.sunday) {
                    Timestamp? ultimoReset = userDoc['ultimoReset'] as Timestamp?;
                    DateTime fechaReset = ultimoReset?.toDate() ?? DateTime(2000);
                    if (fechaReset.day != hoy.day || fechaReset.month != hoy.month) {
                      FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                        'boletos': 0,
                        'ultimoReset': FieldValue.serverTimestamp(),
                      });
                    }
                  }
                  return const SizedBox.shrink(); 
                }),

                // 2. Tu Sorteo funcional (el que ya tenías)
                Card(
                  child: ListTile(
                    enabled: !yaVioHoy,
                    leading: Icon(Icons.confirmation_number, color: yaVioHoy ? Colors.grey : Colors.purple),
                    title: Text("\$1 Dólar Paypal"),
                    trailing: Text("${userDoc['boletos'] ?? 0} boletos", style: const TextStyle(fontWeight: FontWeight.bold)),
                    onTap: yaVioHoy ? null : () {
                      AdsService.mostrarAnuncioRecompensado(onUserEarnedReward: () {
                        FirebaseFirestore.instance.collection('usuarios').doc(userId).update({
                          'boletos': FieldValue.increment(1),
                          'ultimoClickSorteo': FieldValue.serverTimestamp(),
                        });
                      });
                    },
                  ),
                ),
                
                // 3. Botón informativo de nuevos sorteos
                Card(
                  child: ListTile(
                    leading: Icon(Icons.lock, color: Colors.grey),
                    title: Text("Más Sorteos Pronto"),
                    trailing: Icon(Icons.arrow_forward_ios, size: 16),
                    enabled: false, 
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}