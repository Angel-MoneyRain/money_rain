import 'package:flutter/material.dart';
import 'avisos_screen.dart';
import 'sorteos_screen.dart';
import 'profile_screen.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Comunidad")),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildCommunityButton(context, "Avisos", Icons.notifications, const AvisosScreen()),
          _buildCommunityButton(context, "Sorteos", Icons.card_giftcard, const SorteosScreen()),
          _buildCommunityButton(context, "Tu espacio", Icons.person, const ProfileScreen()),
        ],
      ),
    );
  }

  Widget _buildCommunityButton(BuildContext context, String title, IconData icon, Widget destination) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        leading: Icon(icon, size: 30, color: Colors.purple[800]),
        title: Text(title, style: const TextStyle(fontSize: 18)),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => destination),
          );
        },
      ),
    );
  }
}