import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Email + Password Sign-Up
  Future<Map<String, dynamic>> signUp(String email, String password, String confirmPassword) async {
    if (password != confirmPassword) {
      return {'success': false, 'message': 'Passwords do not match'};
    }

    try {
      final userCred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      final user = userCred.user;
      await user?.sendEmailVerification();

      return {
        'success': true,
        'message': 'Signup successful. Verification email sent.',
        'token': await user!.getIdToken(),
        'user': {
          'id': user.uid,
          'email': user.email,
        }
      };
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': e.message ?? 'Signup failed'};
    }
  }

  /// Email + Password Sign-In
  Future<Map<String, dynamic>> signIn(String email, String password) async {
    try {
      final userCred = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final user = userCred.user;

      // Permettre la connexion même si l'email n'est pas vérifié
      return {
        'success': true,
        'message': 'Login successful',
        'emailVerified': user?.emailVerified ?? false, // Pour informer l'application
        'token': await user!.getIdToken(),
        'user': {
          'id': user.uid,
          'email': user.email,
        }
      };
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': e.message ?? 'Échec de connexion'};
    }
  }



  /// Google Sign-In
  Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) return {'success': false, 'message': 'Google sign-in aborted'};

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCred = await _auth.signInWithCredential(credential);
      final user = userCred.user;

      return {
        'success': true,
        'message': 'Google login successful',
        'token': await user!.getIdToken(),
        'user': {
          'id': user.uid,
          'email': user.email,
          'name': user.displayName ?? '',
          'photoUrl': user.photoURL ?? '',
        }
      };
    } catch (e) {
      return {'success': false, 'message': 'Google sign-in failed: $e'};
    }
  }

  /// Send Password Reset Email
  Future<Map<String, dynamic>> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return {'success': true, 'message': 'Reset link sent to $email'};
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  /// Get current user
  User? get currentUser => _auth.currentUser;

  /// Sign out
  /// Disconnects the user from Firebase and Google, and resets SharedPreferences
  static Future<void> signOut() async {
    // Déconnexion de Firebase
    await FirebaseAuth.instance.signOut();

    // Déconnexion de Google
    await GoogleSignIn().signOut();

    // Réinitialisation des préférences
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('rememberMe', false);
  }
}
