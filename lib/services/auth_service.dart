import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  // En versiones nuevas, GoogleSignIn ya no requiere 'scopes' obligatoriamente
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Future<User?> signInWithGoogle() async {
    try {
      // 1. Inicia el proceso de Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      // 2. Obtiene las credenciales
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // 3. Crea la credencial para Firebase usando el nuevo formato de accessToken/idToken
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken!,
        idToken: googleAuth.idToken!,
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