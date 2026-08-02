import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:money_rain/services/auth_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key}); 

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _esCorreoValido(String email) {
    return RegExp(r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$").hasMatch(email);
  }

  Future<void> _login() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Por favor, rellena el correo y la contraseña."), backgroundColor: Colors.orange),
      );
      return;
    }

    if (!_esCorreoValido(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Por favor, ingresa un correo electrónico válido."), backgroundColor: Colors.orange),
      );
      return;
    }

    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      if (!mounted) return; 
      
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HomeScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Correo o contraseña incorrectos. Por favor, verifica tu información."),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _register() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Debes rellenar el correo y la contraseña para registrarte."), backgroundColor: Colors.orange),
      );
      return;
    }

    if (!_esCorreoValido(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("El correo ingresado no es válido."), backgroundColor: Colors.orange),
      );
      return;
    }

    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("La contraseña debe tener al menos 6 caracteres."), backgroundColor: Colors.orange),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HomeScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al registrar: ${e.toString()}"), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _recuperarContrasena() async {
    String correo = _emailController.text.trim();

    if (correo.isEmpty || !_esCorreoValido(correo)) {
      await showDialog(
        context: context,
        builder: (context) {
          final TextEditingController correoRecuperacionController = TextEditingController();
          return AlertDialog(
            title: const Text("Recuperar Contraseña"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Ingresa tu correo electrónico registrado para enviarte las instrucciones."),
                const SizedBox(height: 10),
                TextField(
                  controller: correoRecuperacionController,
                  decoration: const InputDecoration(labelText: "Correo electrónico"),
                  keyboardType: TextInputType.emailAddress,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancelar"),
              ),
              ElevatedButton(
                onPressed: () async {
                  String emailEnvio = correoRecuperacionController.text.trim();
                  if (emailEnvio.isNotEmpty && _esCorreoValido(emailEnvio)) {
                    Navigator.pop(context);
                    await _enviarCorreoFirebase(emailEnvio);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Ingresa un correo válido."), backgroundColor: Colors.orange),
                    );
                  }
                },
                child: const Text("Enviar"),
              ),
            ],
          );
        },
      );
    } else {
      await _enviarCorreoFirebase(correo);
    }
  }

  Future<void> _enviarCorreoFirebase(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Correo de recuperación enviado. Revisa tu bandeja de entrada."),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: ${e.toString()}"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Iniciar Sesión")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24.0, 16.0, 24.0, 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/logos/MoneyRainLogo2.jpeg', 
                height: 110,
                width: 110,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 110,
                    width: 110,
                    decoration: BoxDecoration(
                      color: Colors.purple.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.bolt_rounded, size: 60, color: Colors.purple),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Bienvenido a MoneyRain",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.purple),
            ),
            const SizedBox(height: 4),
            const Text(
              "Ingresa tu correo y contraseña para continuar, o hazlo de forma automática con Google.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _emailController, 
              decoration: const InputDecoration(
                labelText: "Correo electrónico",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email_outlined),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _passwordController, 
              decoration: const InputDecoration(
                labelText: "Contraseña", 
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock_outline),
              ), 
              obscureText: true,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _recuperarContrasena,
                child: const Text(
                  "¿Olvidaste tu contraseña?", 
                  style: TextStyle(color: Colors.purple),
                ),
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _login,
                child: const Text("Ingresar", style: TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.purple),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _register,
                child: const Text("Registrarme con correo", style: TextStyle(fontSize: 16, color: Colors.purple)),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text("o", style: TextStyle(color: Colors.grey)),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 1,
                ),
                onPressed: () async {
                  final user = await AuthService().signInWithGoogle();
                  if (user != null) {
                    if (!mounted) return;
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const HomeScreen()),
                    );
                  } else {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Error al iniciar sesión con Google")),
                    );
                  }
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.g_mobiledata, size: 30, color: Colors.red),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      "Continuar con Google", 
                      style: TextStyle(fontSize: 15, color: Colors.black87, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Texto informativo con enlace interactivo a la Política de Privacidad
            GestureDetector(
              onTap: () async {
                final Uri url = Uri.parse('https://angel-moneyrain.github.io/moneyrain-privacy/');
                // Usamos url_launcher para abrir la página web
                // Asegúrate de importar 'package:url_launcher/url_launcher.dart';
                if (await canLaunchUrl(url)) {
                  await launchUrl(url, mode: LaunchMode.externalApplication);
                }
              },
              child: const Text.rich(
                TextSpan(
                  text: "Al continuar o registrarte, aceptas nuestros Términos de Servicio y la ",
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                  children: [
                    TextSpan(
                      text: "Política de Privacidad",
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.purple,
                        decoration: TextDecoration.underline,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    TextSpan(
                      text: ".",
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}