import 'dart:io';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;

class UserService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final DatabaseReference _database;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  UserService() {
    // Initialiser avec l'URL spécifique de votre instance Firebase Realtime Database
    FirebaseDatabase database = FirebaseDatabase.instance;
    database.databaseURL =
        "https://uberchef-b77fe-default-rtdb.firebaseio.com/";
    _database = database.ref('users');
  }

  // Obtenir l'ID de l'utilisateur actuel
  String? get currentUserId => _auth.currentUser?.uid;

  User? get currentUser => _auth.currentUser;

  // Cache pour éviter des requêtes répétées
  final Map<String, Map<String, dynamic>> _userCache = {};

  // Récupérer les données du profil utilisateur
  Future<Map<String, dynamic>?> getUserProfile(
    String userId, {
    bool forceRefresh = false,
  }) async {
    // Vérifier si l'utilisateur est dans le cache et qu'on ne force pas le rafraîchissement
    if (!forceRefresh && _userCache.containsKey(userId)) {
      return _userCache[userId];
    }

    try {
      final snapshot = await _database.child(userId).get();

      if (snapshot.exists) {
        final userData = Map<String, dynamic>.from(snapshot.value as Map);

        // Mettre à jour le cache
        _userCache[userId] = userData;

        return userData;
      } else {
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la récupération du profil: $e');
      }
      return null;
    }
  }

  Future<bool> updateProfileImage(String uid, String imagePath) async {
    try {
      // Si c'est un chemin d'asset (pas un fichier)
      if (imagePath.startsWith('assets/')) {
        // Stocker le chemin de l'asset dans profilePicture, pas dans photoUrl
        await updateUserProfile(uid, {
          'profilePicture': imagePath,
          'photoUrl': null // Effacer l'ancienne URL
        });
      } else {
        // Pour les fichiers locaux (caméra/galerie), utiliser Firebase Storage
        final File imageFile = File(imagePath);
        final storageRef = _storage
            .ref()
            .child('profile_images')
            .child('profile_$uid.png');

        await storageRef.putFile(imageFile);
        final String downloadURL = await storageRef.getDownloadURL();
        await updateUserProfile(uid, {'photoUrl': downloadURL, 'profilePicture': null});
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la mise à jour de l\'image de profil: $e');
      }
      return false;
    }
  }


  // Créer ou mettre à jour un profil utilisateur
  Future<bool> createOrUpdateProfile(Map<String, dynamic> userData) async {
    try {
      final String userId = userData['id'] as String;

      // Gérer l'image de profil si elle existe
      if (userData['profilePicture'] != null) {
        final String imagePath = userData['profilePicture'] as String;

        // Si c'est un fichier local (pas une URL)
        if (!imagePath.startsWith('http') && !imagePath.startsWith('https')) {
          final File imageFile = File(imagePath);
          if (await imageFile.exists()) {
            // Télécharger l'image vers Firebase Storage
            final String fileName =
                'profile_${userId}_${DateTime.now().millisecondsSinceEpoch}${path.extension(imagePath)}';
            final Reference ref = _storage
                .ref()
                .child('profile_images')
                .child(fileName);

            final uploadTask = ref.putFile(imageFile);
            final snapshot = await uploadTask;

            // Obtenir l'URL de l'image
            final String downloadURL = await snapshot.ref.getDownloadURL();

            // Remplacer le chemin local par l'URL
            userData['photoUrl'] = downloadURL;
          }
        }
      }

      // Si c'est un nouvel utilisateur, ajouter des champs supplémentaires
      if (!(await _database.child(userId).get()).exists) {
        userData['memberSince'] = DateFormat(
          'MMMM yyyy',
        ).format(DateTime.now());
        userData['stars'] = 0.0;
        userData['mealsCompleted'] = 0;
        userData['verified'] = false;
      }

      // Enregistrer dans la base de données
      await _database.child(userId).update(userData);

      // Mettre à jour le cache
      if (_userCache.containsKey(userId)) {
        _userCache[userId]?.addAll(userData);
      } else {
        _userCache[userId] = userData;
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la création/mise à jour du profil: $e');
      }
      return false;
    }
  }

  // Mettre à jour des champs spécifiques
  Future<bool> updateUserFields(
    String userId,
    Map<String, dynamic> fields,
  ) async {
    try {
      await _database.child(userId).update(fields);

      // Mettre à jour le cache
      if (_userCache.containsKey(userId)) {
        _userCache[userId]?.addAll(fields);
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la mise à jour des champs: $e');
      }
      return false;
    }
  }

  // Supprimer un profil utilisateur
  Future<bool> deleteUserProfile(String userId) async {
    try {
      await _database.child(userId).remove();
      _userCache.remove(userId);
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la suppression du profil: $e');
      }
      return false;
    }
  }

  // Envoyer une réinitialisation de mot de passe
  Future<Map<String, dynamic>> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return {
        'success': true,
        'message': 'Email de réinitialisation envoyé avec succès',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Erreur lors de l\'envoi de l\'email: $e',
      };
    }
  }

  // Rechercher un profil utilisateur par email
  Future<Map<String, dynamic>?> getProfileByEmail(String email) async {
    try {
      if (email.isEmpty) {
        if (kDebugMode) {
          print('getProfileByEmail: email vide');
        }
        return null;
      }

      if (kDebugMode) {
        print('Recherche par email: $email');
      }

      // Normaliser l'email pour la recherche
      email = email.toLowerCase().trim();

      // Dans Firebase Realtime Database, recherche par propriété
      final snapshot =
          await _database.orderByChild('email').equalTo(email).get();

      if (kDebugMode) {
        print('Snapshot exists: ${snapshot.exists}');
      }

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        final String userId = data.keys.first.toString();
        final userData = Map<String, dynamic>.from(data[userId] as Map);
        userData['id'] = userId;

        if (kDebugMode) {
          print(
            'Profil trouvé par email: ${userData['email']} avec ID: $userId',
          );
        }

        return userData;
      }

      // Si aucun résultat, parcourir tous les utilisateurs et comparer les emails
      // Cette approche est plus coûteuse mais peut trouver des cas où l'email a été stocké différemment
      final allUsersSnapshot = await _database.get();
      if (allUsersSnapshot.exists) {
        final allUsers = allUsersSnapshot.value as Map<dynamic, dynamic>;

        for (final entry in allUsers.entries) {
          final userData = Map<String, dynamic>.from(entry.value as Map);
          if (userData['email']?.toString().toLowerCase().trim() == email) {
            userData['id'] = entry.key.toString();

            if (kDebugMode) {
              print(
                'Profil trouvé par recherche complète: ${userData['email']} avec ID: ${userData['id']}',
              );
            }

            return userData;
          }
        }
      }

      if (kDebugMode) {
        print('Aucun profil trouvé avec cet email après recherche approfondie');
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur getProfileByEmail: $e');
      }
      return null;
    }
  }

  Future<Map<String, dynamic>?> getCurrentUserProfile() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      final snapshot = await _database.child(user.uid).get();
      if (snapshot.exists) {
        final data = Map<String, dynamic>.from(snapshot.value as Map);
        return {'id': user.uid, 'email': user.email, ...data};
      } else {
        return {'id': user.uid, 'email': user.email, 'name': user.displayName};
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la récupération du profil: $e');
      }
      return null;
    }
  }

  Future<bool> migrateUserData(String sourceId, String targetId) async {
    try {
      final snapshot = await _database.child(sourceId).get();

      if (snapshot.exists) {
        // Copier les données
        final data = Map<String, dynamic>.from(snapshot.value as Map);

        // Ajouter l'horodatage
        data['updatedAt'] = ServerValue.timestamp;

        // Écrire les données vers la nouvelle destination
        await _database.child(targetId).set(data);

        if (kDebugMode) {
          print('Données migrées avec succès de $sourceId vers $targetId');
        }
        return true;
      }

      if (kDebugMode) {
        print('Aucune donnée à migrer');
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la migration: $e');
      }
      return false;
    }
  }

  // Rechercher des utilisateurs par nom
  Future<List<Map<String, dynamic>>> searchUsersByName(String query) async {
    try {
      if (query.isEmpty) return [];

      // Dans Firebase Realtime Database, nous utilisons orderByChild et startAt/endAt pour les filtres
      final snapshot = await _database
          .orderByChild('name')
          .startAt(query)
          .endAt('$query\uf8ff')
          .limitToFirst(20)
          .get();

      if (!snapshot.exists) return [];

      final Map<dynamic, dynamic> data = snapshot.value as Map;
      List<Map<String, dynamic>> results = [];

      data.forEach((key, value) {
        final userData = Map<String, dynamic>.from(value as Map);
        userData['id'] = key;
        results.add(userData);
      });

      return results;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la recherche d\'utilisateurs: $e');
      }
      return [];
    }
  }

  // Méthode spécifique pour créer un profil après inscription
  Future<bool> createNewUserProfile(User firebaseUser, {String? displayName}) async {
    try {
      // Vérifier si l'utilisateur existe déjà dans la base de données
      final existingProfile = await getUserProfile(firebaseUser.uid);
      if (existingProfile != null) {
        if (kDebugMode) {
          print('Le profil existe déjà pour cet utilisateur');
        }
        return true; // Le profil existe déjà, considéré comme un succès
      }

      // Créer un nouveau profil utilisateur
      final Map<String, dynamic> newUserData = {
        'id': firebaseUser.uid,
        'email': firebaseUser.email,
        'name': displayName ?? firebaseUser.displayName ?? firebaseUser.email?.split('@').first ?? 'Utilisateur',
        'emailVerified': firebaseUser.emailVerified,
        'memberSince': DateFormat('MMMM yyyy').format(DateTime.now()),
        'stars': 0.0,
        'mealsCompleted': 0,
        'verified': false,
        'createdAt': ServerValue.timestamp,
      };

      // Si l'utilisateur a une photo de profil dans Firebase Auth
      if (firebaseUser.photoURL != null) {
        newUserData['photoUrl'] = firebaseUser.photoURL;
      }

      // Enregistrer dans la base de données
      await _database.child(firebaseUser.uid).set(newUserData);

      // Mettre à jour le cache
      _userCache[firebaseUser.uid] = newUserData;

      if (kDebugMode) {
        print('Profil utilisateur créé avec succès pour ${firebaseUser.email}');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la création du profil après inscription: $e');
      }
      return false;
    }
  }

  // Supprimer le compte utilisateur et les données associées
  Future<bool> deleteUserAccount() async {
    try {
      final uid = currentUserId;
      if (uid == null) throw Exception('Aucun utilisateur authentifié trouvé');

      // Supprimer le document de profil
      await _database.child(uid).remove();

      // Supprimer l'image de profil
      final storageRef = _storage
          .ref()
          .child('profile_images')
          .child('profile_$uid.jpg');
      try {
        await storageRef.delete();
      } catch (e) {
        // L'image peut ne pas exister, ignorer cette erreur
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la suppression du compte utilisateur: $e');
      }
      return false;
    }
  }

  // Rechercher des utilisateurs avec des filtres
  // Note: La géolocalisation est limitée dans Realtime Database, une implémentation complète
  // nécessiterait une solution personnalisée comme GeoFire
  Future<List<Map<String, dynamic>>> searchNearbyUsers({
    Map<String, dynamic>? location,
    double? maxDistance,
    Map<String, dynamic>? filters,
    int limit = 20,
  }) async {
    try {
      DatabaseReference ref = _database;
      Query query = ref.limitToFirst(limit);
      // Appliquer un filtre simple si fourni
      if (filters != null && filters.isNotEmpty) {
        String? filterKey = filters.keys.first;
        dynamic filterValue = filters[filterKey];

        if (filterValue != null) {
          query = ref
              .orderByChild(filterKey)
              .equalTo(filterValue)
              .limitToFirst(limit);
        }
      }

      final snapshot = await query.get();

      if (!snapshot.exists) return [];

      final Map<dynamic, dynamic> data = snapshot.value as Map;
      List<Map<String, dynamic>> results = [];

      data.forEach((key, value) {
        final userData = Map<String, dynamic>.from(value as Map);
        userData['id'] = key;
        results.add(userData);
      });

      return results;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la recherche d\'utilisateurs: $e');
      }
      return [];
    }
  }



  // Connexion avec email et mot de passe
  Future<Map<String, dynamic>> signInWithEmailPassword(String email, String password) async {
    try {
      // Tentative de connexion avec Firebase Auth
      final UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = userCredential.user;
      if (user == null) {
        return {
          'success': false,
          'message': 'Échec de connexion, veuillez réessayer',
        };
      }

      // Obtenir ou créer le profil utilisateur
      Map<String, dynamic>? userProfile = await getUserProfile(user.uid);

      // Si le profil n'existe pas encore, le créer
      if (userProfile == null) {
        await createNewUserProfile(user);
        userProfile = await getUserProfile(user.uid, forceRefresh: true);
      }

      return {
        'success': true,
        'message': 'Connexion réussie',
        'user': user,
        'profile': userProfile,
      };
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'user-not-found':
          message = 'Aucun utilisateur trouvé avec cet email';
          break;
        case 'wrong-password':
          message = 'Mot de passe incorrect';
          break;
        case 'user-disabled':
          message = 'Ce compte a été désactivé';
          break;
        case 'too-many-requests':
          message = 'Trop de tentatives échouées. Veuillez réessayer plus tard';
          break;
        default:
          message = 'Erreur de connexion: ${e.message}';
      }
      return {
        'success': false,
        'message': message,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Une erreur est survenue: $e',
      };
    }
  }

  // Méthode pour traiter l'inscription et créer un profil
  Future<Map<String, dynamic>> signUpAndCreateProfile(
      String email,
      String password,
      {String? displayName}
      ) async {
    try {
      // Créer l'utilisateur avec Firebase Auth
      final UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = userCredential.user;
      if (user == null) {
        return {
          'success': false,
          'message': 'Échec de création du compte',
        };
      }

      // Mettre à jour le nom d'affichage si fourni
      if (displayName != null && displayName.isNotEmpty) {
        await user.updateDisplayName(displayName);
      }

      // Envoyer un email de vérification
      await user.sendEmailVerification();

      // Créer le profil utilisateur dans Realtime Database
      final bool profileCreated = await createNewUserProfile(user, displayName: displayName);

      if (!profileCreated) {
        return {
          'success': true,
          'message': 'Compte créé mais problème avec le profil. Connectez-vous pour réessayer.',
          'user': user,
        };
      }

      return {
        'success': true,
        'message': 'Compte créé avec succès. Veuillez vérifier votre email.',
        'user': user,
      };
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'email-already-in-use':
          message = 'Cet email est déjà utilisé par un autre compte';
          break;
        case 'invalid-email':
          message = 'Adresse email invalide';
          break;
        case 'weak-password':
          message = 'Le mot de passe est trop faible';
          break;
        default:
          message = 'Erreur d\'inscription: ${e.message}';
      }
      return {
        'success': false,
        'message': message,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Une erreur est survenue: $e',
      };
    }
  }

  // Mettre à jour le profil d'un utilisateur existant
  Future<bool> updateUserProfile(String uid, Map<String, dynamic> userData) async {
    try {
      // Mettre à jour uniquement les champs fournis
      await _database.child(uid).update(userData);

      // Mettre à jour le cache
      if (_userCache.containsKey(uid)) {
        _userCache[uid] = {...?_userCache[uid], ...userData};
      }

      if (kDebugMode) {
        print('Profil utilisateur mis à jour avec succès');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la mise à jour du profil: $e');
      }
      return false;
    }
  }


  // Télécharger une image de profil
  Future<bool> uploadProfileImage(String uid, File imageFile) async {
    try {
      final storageRef = _storage
          .ref()
          .child('profile_images')
          .child('profile_$uid.jpg');

      // Télécharger l'image
      await storageRef.putFile(imageFile);

      // Obtenir l'URL de téléchargement
      final String downloadURL = await storageRef.getDownloadURL();

      // Mettre à jour le profil avec l'URL de l'image
      await updateUserProfile(uid, {'photoUrl': downloadURL});

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors du téléchargement de l\'image de profil: $e');
      }
      return false;
    }
  }
}
