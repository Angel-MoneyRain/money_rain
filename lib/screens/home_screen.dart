import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'; // ¡Esta es vital!
import 'package:money_rain/screens/login_screen.dart'; // Ajusta esto según tu estructura de carpetas
import 'community_screen.dart'; // Asegúrate de que la ruta sea correcta
import 'notifications_panel.dart'; // Asegúrate de que la ruta sea correcta

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    checkAuth(); // Llamamos a la función al iniciar la pantalla
  }

  void checkAuth() {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      print("¡Conexión exitosa! El usuario es: ${user.email}");
    } else {
      print("Aún no hay nadie logueado");
    }
  }

  // Lista de pantallas
  final List<Widget> _pages = <Widget>[
    AppsScreen(),
    const CommunityScreen(),
    const Center(child: Text('Sobre la app')),
    const Center(child: Text('Check-in')),
    const Center(child: Text('Apoyo')),
  ];
  

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.purple[800],
        centerTitle: true, // <--- Esto centra el título
        // El icono de salir ahora va aquí, a la izquierda
        leading: IconButton(
          icon: const Icon(Icons.logout, color: Colors.white),
          onPressed: () async {
            await FirebaseAuth.instance.signOut();
            if (!context.mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const LoginScreen()),
            );
          },
        ),
        title: Text('MoneyRain', style: GoogleFonts.dancingScript(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.yellowAccent)),
        actions: [
          Stack(
            alignment: Alignment.topRight,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications, color: Colors.white),
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                      ),
                      builder: (context) => const NotificationsPanel(), // Asegúrate de importar tu panel
                    );
                  },
                ),
              // Este es el puntito rojo que indica "novedades"
              const Padding(
                padding: EdgeInsets.only(top: 19, right: 19),
                child: CircleAvatar(
                  radius: 5,
                  backgroundColor: Colors.red,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('Nivel 1', style: TextStyle(fontSize: 10, color: Colors.white)),
                Container(
                  width: 100, height: 10,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(5), color: Colors.white24),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: const LinearProgressIndicator(value: 0.4, backgroundColor: Colors.transparent, valueColor: AlwaysStoppedAnimation<Color>(Colors.greenAccent)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
        // 1. La pantalla que cambia según el botón
        Expanded(
          child: _pages[_selectedIndex],
        ),
        // 2. El Banner de Anuncio que siempre se queda abajo
        Container(
          height: 50,
          width: double.infinity,
          color: Colors.black12,
          child: const Center(child: Text("Espacio para Banner de Anuncio")),
        ),
      ],
    ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.purple[800],
        selectedItemColor: Colors.yellowAccent,
        unselectedItemColor: Colors.white70,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.apps), label: 'Apps'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Comunidad'),
          BottomNavigationBarItem(icon: Icon(Icons.info), label: 'Sobre'),
          BottomNavigationBarItem(icon: Icon(Icons.check_circle), label: 'Check-in'),
          BottomNavigationBarItem(icon: Icon(Icons.attach_money), label: 'Apoyo'),
        ],
      ),
    );
  }
}

// AQUÍ EMPIEZA LA PANTALLA DE APPS QUE PEDISTE
class AppsScreen extends StatelessWidget {
  // Opciones actualizadas según tus requerimientos
  final List<Map<String, dynamic>> opciones = [
    {'title': 'Todas las aplicaciones', 'icon': Icons.apps_outlined},
    {'title': 'Categorías', 'icon': Icons.category_outlined},
    {'title': 'Métodos de retiro', 'icon': Icons.payments_outlined},
    {'title': 'Filtros', 'icon': Icons.filter_list},
  ];

  AppsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: opciones.length,
      itemBuilder: (context, index) {
        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: Icon(opciones[index]['icon'], color: Colors.purple[800]),
            title: Text(
              opciones[index]['title'],
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            onTap: () {
              if (opciones[index]['title'] == 'Todas las aplicaciones') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AllAppsScreen()),
                );
              } else if (opciones[index]['title'] == 'Categorías') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CategoriesScreen()),
                );
              } else if (opciones[index]['title'] == 'Métodos de retiro') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const WithdrawalScreen()),
                );
              } else if (opciones[index]['title'] == 'Filtros') {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const FiltersScreen()),
                );
              }
            },
          ),
        );
      },
    );
  }
}
class AllAppsScreen extends StatelessWidget {
  const AllAppsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Todas las aplicaciones')),
      body: StreamBuilder<QuerySnapshot>(
        // Usamos 'apps' que es el nombre de tu colección
        stream: FirebaseFirestore.instance.collection('apps').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Text('Error al cargar datos'));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.requireData;

          return ListView.builder(
            itemCount: data.size,
            itemBuilder: (context, index) {
              var app = data.docs[index];
              
              // Accedemos a los campos de tu base de datos
              String nombre = app['nombre'] ?? 'Sin nombre';
              List categorias = app['categorias'] ?? [];
              var minimoRetiro = app['minimo_retiro'] ?? 0;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: const Icon(Icons.apps, color: Colors.purple),
                  title: Text(nombre),
                  subtitle: Text('Categorías: ${categorias.join(', ')}'),
                  trailing: Text('\$$minimoRetiro'),
                  onTap: () {
                    // Aquí podremos navegar al detalle de la app
                    print('Seleccionaste: $nombre');
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  // He añadido 'Normales' al inicio de la lista
  final List<Map<String, dynamic>> categories = const [
    {'name': 'Normales', 'icon': Icons.star_border, 'color': Colors.amber},
    {'name': 'Juegos', 'icon': Icons.videogame_asset, 'color': Colors.orange},
    {'name': 'Caminata', 'icon': Icons.directions_walk, 'color': Colors.green},
    {'name': 'Encuestas', 'icon': Icons.assignment, 'color': Colors.blue},
    {'name': 'Pasivas', 'icon': Icons.show_chart, 'color': Colors.purple},
    {'name': 'Check-in', 'icon': Icons.calendar_today, 'color': Colors.red},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categorías'),
        backgroundColor: Colors.purple[800], // Mantenemos el estilo de tu marca
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, 
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.5,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          return Card(
            elevation: 3,
            child: InkWell(
              onTap: () {
                print('Entrando a: ${categories[index]['name']}');
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(categories[index]['icon'], size: 40, color: categories[index]['color']),
                  const SizedBox(height: 8),
                  Text(categories[index]['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
class WithdrawalScreen extends StatelessWidget {
  const WithdrawalScreen({super.key});

  // Lista exacta según tus indicaciones
  final List<Map<String, dynamic>> metodos = const [
    {'name': 'Criptomonedas', 'icon': Icons.currency_bitcoin, 'color': Colors.orange},
    {'name': 'Paypal', 'icon': Icons.payment, 'color': Colors.blue},
    {'name': 'Diamantes Free Fire', 'icon': Icons.games, 'color': Colors.red},
    {'name': 'Mercado Pago', 'icon': Icons.account_balance_wallet, 'color': Colors.lightBlue},
    {'name': 'Recargas Telefónicas', 'icon': Icons.phone_android, 'color': Colors.green},
    {'name': 'Tarjetas de Regalo', 'icon': Icons.card_giftcard, 'color': Colors.purple},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Métodos de Retiro'),
        backgroundColor: Colors.purple[800],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(10),
        itemCount: metodos.length,
        itemBuilder: (context, index) {
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: metodos[index]['color'].withOpacity(0.1),
                child: Icon(metodos[index]['icon'], color: metodos[index]['color']),
              ),
              title: Text(metodos[index]['name']),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                print('Retirar vía: ${metodos[index]['name']}');
              },
            ),
          );
        },
      ),
    );
  }
}class FiltersScreen extends StatefulWidget {
  const FiltersScreen({super.key});

  @override
  State<FiltersScreen> createState() => _FiltersScreenState();
}

class _FiltersScreenState extends State<FiltersScreen> {
  // Lista de filtros combinados
  final Map<String, bool> filtros = {
    'Normales': false,
    'Juegos': false,
    'Caminata': false,
    'Encuestas y Ofertas': false,
    'Pasivas': false,
    'Entra a Diario': false,
    'Criptomonedas': false,
    'PayPal': false,
    'Diamantes Free Fire': false,
    'Mercado Pago': false,
    'Recargas Telefónicas': false,
    'Tarjetas de Regalo': false,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Filtros'),
        backgroundColor: Colors.purple[800],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: filtros.keys.map((String key) {
                return CheckboxListTile(
                  title: Text(key),
                  value: filtros[key],
                  activeColor: Colors.purple[800],
                  onChanged: (bool? value) {
                    setState(() {
                      filtros[key] = value!;
                    });
                  },
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple[800],
                minimumSize: const Size(double.infinity, 50),
              ),
              onPressed: () {
                // Aquí aplicaremos la lógica de filtrado
                print('Filtros seleccionados: ${filtros.entries.where((e) => e.value).map((e) => e.key)}');
                Navigator.pop(context); // Volver atrás después de filtrar
              },
              child: const Text('Aplicar Filtros', style: TextStyle(color: Colors.white, fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }
}