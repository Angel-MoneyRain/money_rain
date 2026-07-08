import 'package:flutter/foundation.dart'; // NECESARIO para que debugPrint funcione
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // En la versión 7.x, GoogleSignIn DEBE ser instanciado con scopes
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email'],
  );

  Future<User?> signInWithGoogle() async {
    try {
      // 1. Inicia el proceso
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      // 2. Obtiene las credenciales
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // 3. Crea la credencial para Firebase
      // En la versión 7.x, accedemos a los campos así:
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Inicia sesión en Firebase
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      return userCredential.user;
    } catch (e) {
      debugPrint("Error de autenticación: $e");
      return null;
    }
  }
}