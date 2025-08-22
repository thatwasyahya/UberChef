import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/UserService.dart';
import 'auth_screen.dart';
import 'search_page.dart';
import 'historique_page.dart';
import 'messages_page.dart';
import 'profile_page.dart';
import 'add_offer_page.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final UserService _userService = UserService();
  Map<String, dynamic>? user;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUserData();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshUserData();
    }
    super.didChangeAppLifecycleState(state);
  }

  Future<void> _refreshUserData() async {
    try {
      final freshUserData = await _userService.getCurrentUserProfile();
      if (freshUserData != null && mounted) {
        setState(() {
          user = freshUserData;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur lors du rafraîchissement des données: $e');
      }
    }
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      if (kDebugMode) {
        print('Début du chargement des données utilisateur');
      }

      // Récupération des données utilisateur
      final currentUser = _userService.currentUser;
      if (kDebugMode) {
        print(
          'Chargement du profil pour utilisateur: ${currentUser?.uid} - ${currentUser?.email}',
        );
      }

      if (currentUser == null && mounted) {
        if (kDebugMode) {
          print('Aucun utilisateur connecté, redirection vers AuthScreen');
        }
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const AuthScreen()),
        );
        return;
      }

      // Mécanisme de timeout pour éviter le blocage indéfini
      bool timeoutOccurred = false;
      Future.delayed(const Duration(seconds: 15)).then((_) {
        if (_isLoading && mounted) {
          timeoutOccurred = true;
          if (kDebugMode) {
            print(
              'TIMEOUT: Chargement du profil trop long, continuation avec profil par défaut',
            );
          }
          // Forcer la continuation si toujours en chargement après 15 secondes
          setState(() {
            _isLoading = false;
            if (user == null && currentUser != null) {
              // Créer un profil minimal pour éviter les crashs
              user = {
                'id': currentUser.uid,
                'name': currentUser.displayName ?? 'Utilisateur',
                'email': currentUser.email ?? '',
                'verified': false,
                'memberSince': DateTime.now().toString().substring(0, 10),
              };
            }
          });
        }
      });

      // D'abord, essayer de récupérer le profil par ID
      if (kDebugMode) {
        print('Tentative de récupération du profil par ID');
      }

      try {
        // Tentative avec timeout interne
        user = await _userService.getCurrentUserProfile().timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            if (kDebugMode) {
              print('TIMEOUT: getCurrentUserProfile() a pris trop de temps');
            }
            return null;
          },
        );

        if (kDebugMode) {
          print(
            'Résultat de getCurrentUserProfile: ${user != null ? "Profil trouvé" : "Profil non trouvé"}',
          );
        }
      } catch (e) {
        if (kDebugMode) {
          print('Erreur lors de la récupération du profil par ID: $e');
        }
      }

      if (user == null && currentUser?.email != null) {
        // Si aucun profil n'est trouvé par ID, essayer par email
        if (kDebugMode) {
          print(
            'Profil non trouvé par ID, recherche par email: ${currentUser!.email}',
          );
        }

        try {
          user = await _userService
              .getProfileByEmail(currentUser!.email!)
              .timeout(const Duration(seconds: 5));

          if (user != null) {
            if (kDebugMode) {
              print(
                'Profil trouvé par email: ${user!['email']} avec ID: ${user!['id']}',
              );
            }

            user!['id'] = currentUser.uid;
            await _userService.createOrUpdateProfile(user!);
          }
        } catch (e) {
          if (kDebugMode) {
            print('Erreur lors de la recherche par email: $e');
          }
        }
      }

      // Si toujours aucun profil trouvé, créer un nouveau
      if (user == null && currentUser != null && !timeoutOccurred) {
        if (kDebugMode) {
          print('Création d\'un nouveau profil pour: ${currentUser.uid}');
        }

        final Map<String, dynamic> basicProfile = {
          'id': currentUser.uid,
          'name': currentUser.displayName ?? 'Utilisateur',
          'email': currentUser.email ?? '',
          'photoUrl': currentUser.photoURL,
          'phone': '',
          'address': '',
          'bio': 'Aucune bio fournie.',
          'verified': false,
          'mealsCompleted': 0,
          'dateOfBirth': '',
          'profileImagePath': '',
          'createdAt': DateTime.now().millisecondsSinceEpoch,
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
          'memberSince': DateTime.now().toString().substring(0, 10),
        };

        try {
          await _userService
              .createOrUpdateProfile(basicProfile)
              .timeout(const Duration(seconds: 5));
          user = basicProfile;
        } catch (e) {
          if (kDebugMode) {
            print('Erreur lors de la création du profil: $e');
          }
          user =
              basicProfile; // Utiliser le profil même si l'enregistrement échoue
        }
      }

      // Log du résultat final
      if (kDebugMode) {
        if (user != null) {
          print('Profil final chargé: ${user!['name']} (${user!['email']})');
        } else {
          print('Aucun profil n\'a pu être chargé ou créé');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Erreur générale lors du chargement des données: $e');
      }
    } finally {
      if (kDebugMode) {
        print('Fin de la méthode _loadUserData');
      }
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  int _currentIndex = 0;
  late AnimationController _animationController;
  final List<String> _titles = [
    'Recherche',
    'Historique',
    'Messages',
    'Profil',
  ];

  // Dans _MainPageState
  void updateUserData(Map<String, dynamic> updatedUser) {
    if (kDebugMode) {
      print('Mise à jour des données utilisateur: $updatedUser');
    }

    // Assurer que l'affichage et la base de données sont synchronisés
    _userService.updateUserProfile(_userService.currentUserId!, updatedUser);

    setState(() {
      user = updatedUser;
    });

    // Forcer un rafraîchissement après mise à jour
    _refreshUserData();
  }

  // Modifiez la méthode _getPages() pour passer cette fonction
  List<Widget> _getPages() {
    final String _ = _userService.currentUserId ?? '';

    return [
      const SearchPage(),
      const HistoriquePage(),
      const MessagesPage(),
      ProfilePage(
        userId: _userService.currentUserId!,
        userData: user,
        onUserDataUpdated: updateUserData, // Ajoutez ce paramètre
      ),
    ];
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animationController.dispose();
    super.dispose();
  }

  void _onTabTapped(int index) {
    if (_currentIndex == index) return;

    setState(() {
      _currentIndex = index;
      _animationController.reset();
      _animationController.forward();
    });
  }

  // Vérifier s'il y a des messages non lus
  bool _hasUnreadMessages() {
    // À implémenter: logique pour vérifier les messages non lus
    return false; // Désactivé pour l'instant
  }

  Widget _buildBottomNavBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomAppBar(
        elevation: 0,
        notchMargin: 10,
        shape: const CircularNotchedRectangle(),
        color: Colors.white,
        child: SizedBox(
          height: 65,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.search_rounded, 'Recherche'),
              _buildNavItem(1, Icons.history_rounded, 'Historique'),
              const SizedBox(width: 60), // Espace pour le FAB
              _buildNavItem(2, Icons.message_rounded, 'Messages'),
              _buildProfileNavItem(3, 'Profil'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final bool isSelected = _currentIndex == index;
    final Color itemColor = isSelected ? Colors.deepOrange : Colors.grey;

    return Expanded(
      child: InkWell(
        onTap: () => _onTabTapped(index),
        splashColor: Colors.deepOrange.withOpacity(0.1),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.only(top: isSelected ? 0 : 4),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, color: itemColor, size: isSelected ? 28 : 24),
                  // Badge de notification pour l'onglet Messages
                  if (index == 2 && _hasUnreadMessages())
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 8,
                          minHeight: 8,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 4),
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: Colors.deepOrange,
                  shape: BoxShape.circle,
                ),
              ),
            ],
            if (!isSelected)
              Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 11,
                  color: itemColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileNavItem(int index, String label) {
    final bool isSelected = _currentIndex == index;
    final Color itemColor = isSelected ? Colors.deepOrange : Colors.grey;

    // Méthode pour obtenir l'image de profil
    ImageProvider _getProfileImage() {
      if (user == null) {
        if (kDebugMode) {
          print('User est null, utilisation de l\'image par défaut');
        }
        return const AssetImage('assets/profile_placeholder.png');
      }

      final String? url = user!['photoUrl'];
      final String? path = user!['profilePicture'];

      if (kDebugMode) {
        print('Données image: photoUrl=$url, profilePicture=$path');
      }

      // Priorité aux images d'assets (chemin local)
      if (path != null && path.startsWith('assets/')) {
        if (kDebugMode) {
          print('Chargement depuis asset: $path');
        }
        return AssetImage(path);
      }
      // Puis essayer les URLs
      else if (url != null && url.isNotEmpty) {
        if (url.startsWith('http')) {
          if (kDebugMode) {
            print('Chargement depuis URL: $url');
          }
          return NetworkImage(url);
        } else if (url.startsWith('assets/')) {
          // Pour la compatibilité avec d'anciennes données
          if (kDebugMode) {
            print('Chargement depuis asset (ancien format): $url');
          }
          return AssetImage(url);
        }
      }

      // Image par défaut si rien n'est trouvé
      if (kDebugMode) {
        print('Aucune image valide trouvée, utilisation de l\'image par défaut');
      }
      return const AssetImage('assets/profile_placeholder.png');
    }

    return Expanded(
      child: InkWell(
        onTap: () => _onTabTapped(index),
        splashColor: Colors.deepOrange.withOpacity(0.1),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: isSelected ? Border.all(color: Colors.deepOrange, width: 2) : null,
              ),
              padding: const EdgeInsets.all(2),
              child: CircleAvatar(
                radius: 12,
                backgroundImage: _getProfileImage(),
              ),
            ),
            const SizedBox(height: 4),
            if (isSelected)
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: Colors.deepOrange,
                  shape: BoxShape.circle,
                ),
              )
            else
              Text(
                label,
                style: GoogleFonts.montserrat(
                  fontSize: 11,
                  color: itemColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Colors.deepOrange),
        ),
      );
    }
    final List<Widget> pages = _getPages();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (Widget child, Animation<double> animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.05, 0.0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: Text(
            _titles[_currentIndex],
            key: ValueKey<String>(_titles[_currentIndex]),
            style: GoogleFonts.montserrat(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.deepOrange,
            ),
          ),
        ),
        actions: [
          if (_currentIndex == 0)
            IconButton(
              icon: const Icon(Icons.filter_list),
              color: Colors.grey[700],
              onPressed: () {
                // Afficher les filtres de recherche
              },
            ),
          if (_currentIndex == 3)
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              color: Colors.grey[700],
              onPressed: () {
                // Ouvrir les paramètres
              },
            ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (Widget child, Animation<double> animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        child: KeyedSubtree(
          key: ValueKey<int>(_currentIndex),
          child: pages[_currentIndex],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepOrange,
        elevation: 6,
        splashColor: Colors.orange[200],
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: const Icon(Icons.add, color: Colors.white, size: 30),
        onPressed: () {
          // Effet visuel au clic
          HapticFeedback.mediumImpact();

          // Navigation vers la page d'ajout d'offre
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddOfferPage()),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }
}
