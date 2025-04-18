import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';

class FirebaseOffersService {
  static final FirebaseOffersService instance = FirebaseOffersService._init();
  final FirebaseDatabase _database = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  FirebaseOffersService._init();

  // Référence à la base de données
  DatabaseReference get _offersReference => _database.ref('offers');


  Future<String?> createOffer(Map<String, dynamic> data) async {
    try {
      // Ajouter l'ID de l'utilisateur si non fourni
      if (!data.containsKey('userId')) {
        final uid = _auth.currentUser?.uid;
        if (uid == null) return null;
        data['userId'] = uid;
      }

      // Ajouter les horodatages
      data['createdAt'] = ServerValue.timestamp;
      data['updatedAt'] = ServerValue.timestamp;

      // Convertir les tags si c'est une chaîne JSON
      if (data['tags'] != null && data['tags'] is String) {
        data['tags'] = jsonDecode(data['tags']);
      }

      // Ajouter les données à Realtime Database
      DatabaseReference newOfferRef = _offersReference.push();
      await newOfferRef.set(data);
      return newOfferRef.key;

    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la création de l\'offre: $e');
      }
      return null;
    }
  }

  // Obtenir toutes les offres
  Future<List<Map<String, dynamic>>> getAllOffers() async {
    try {
      final snapshot = await _offersReference
          .orderByChild('createdAt')
          .get();

      List<Map<String, dynamic>> offers = [];

      if (snapshot.exists && snapshot.value != null) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        data.forEach((key, value) {
          final offer = Map<String, dynamic>.from(value as Map);
          offer['id'] = key; // Ajouter l'ID
          offers.add(offer);
        });
      }

      // Trier par date décroissante (le plus récent en premier)
      offers.sort((a, b) {
        var aCreatedAt = a['createdAt'] ?? 0;
        var bCreatedAt = b['createdAt'] ?? 0;
        return bCreatedAt.compareTo(aCreatedAt);
      });

      return offers;
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors de la récupération des offres: $e');
      }
      return [];
    }
  }

  // Insérer des offres de démonstration
  Future<bool> insertDummyOffers() async {
    try {
      final String currentUserId = _auth.currentUser?.uid ?? 'demo_user';

      List<Map<String, dynamic>> dummyOffers = [
        {
          'userId': currentUserId,
          'image': 'assets/kitchen.jpg',
          'time': '18:30',
          'address': '123 Rue de Paris',
          'persons': 4,
          'meal': 'Pizza Napolitaine',
          'price': 20.0,
          'description': 'Délicieuse pizza napolitaine avec mozzarella di bufala.',
          'tags': ['Italien', 'Fait maison'],
        },
        {
          'userId': currentUserId,
          'image': 'assets/kitchen1.jpg',
          'time': '12:00',
          'address': '456 Avenue de Lyon',
          'persons': 2,
          'meal': 'Pasta al Tartufo',
          'price': 15.0,
          'description': 'Pâtes fraîches avec truffe noire et parmesan affiné.',
          'tags': ['Italien', 'Gourmet'],
        },
        // Autres offres de démonstration...
      ];

      int insertedCount = 0;
      for (final offerData in dummyOffers) {
        final id = await createOffer(offerData);
        if (id != null) insertedCount++;
      }

      if (kDebugMode) {
        print('$insertedCount offres de démonstration insérées');
      }
      return insertedCount > 0;
    } catch (e) {
    if (kDebugMode) {
    print('Erreur lors de l\'insertion des offres de démonstration: $e');
    }
    return false;
    }
  }
}
