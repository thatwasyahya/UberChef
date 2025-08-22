
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../services/UserService.dart';

class EditProfilePage extends StatefulWidget {
  final Map<String, dynamic> userData;

  const EditProfilePage({super.key, required this.userData});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Contrôleurs pour les champs de formulaire
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;
  late TextEditingController _bioController;

  // Image de profil
  String? _profileImagePath;
  final ImagePicker _picker = ImagePicker();

  // Préférences
  final Map<String, bool> _preferences = {
    'Bavard': false,
    'Non-fumeur': false,
    'Musique': false,
    'Animaux acceptés': false,
  };

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() {
    _nameController = TextEditingController(text: widget.userData['name']);
    _emailController = TextEditingController(text: widget.userData['email']);
    _phoneController = TextEditingController(text: widget.userData['phone']);
    _addressController = TextEditingController(
      text: widget.userData['address'],
    );
    _bioController = TextEditingController(text: widget.userData['bio']);
    _profileImagePath = widget.userData['profilePicture'];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _bioController.dispose();
    super.dispose();
  }


  ImageProvider _getProfileImage() {
    if (_profileImagePath == null || _profileImagePath!.isEmpty) {
      return const AssetImage('assets/profile_placeholder.png');
    }

    // Puisque nous utilisons désormais uniquement des assets prédéfinis
    return AssetImage(_profileImagePath!);
  }

  void _showImageSelectionDialog() {
    final List<String> predefinedAvatars = [
      'assets/profile1.png',
      'assets/profile2.png',
      'assets/profile3.png',
      'assets/profile4.png',
      'assets/profile5.png',
      'assets/profile6.png',
      'assets/profile7.png',
      'assets/profile8.png',
      'assets/profile9.png',
      'assets/profile10.png',
      'assets/profile11.png',
      'assets/profile12.png',
      'assets/profile13.png',
      'assets/profile14.png',
      'assets/profile15.png',
      'assets/profile16.png',
      'assets/profile_placeholder.png',
    ];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Choisir un avatar',
          style: GoogleFonts.montserrat(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: predefinedAvatars.length,
            itemBuilder: (context, index) {
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _profileImagePath = predefinedAvatars[index];
                  });
                  Navigator.of(context).pop();
                },
                child: CircleAvatar(
                  backgroundImage: AssetImage(predefinedAvatars[index]),
                  backgroundColor: Colors.grey[200],
                  child: _profileImagePath == predefinedAvatars[index]
                      ? const CircleAvatar(
                    backgroundColor: Colors.deepOrange,
                    radius: 12,
                    child: Icon(Icons.check, color: Colors.white, size: 16),
                  )
                      : null,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Créez un nouveau Map avec les informations mises à jour
        final updatedData = Map<String, dynamic>.from(widget.userData);
        updatedData['name'] = _nameController.text;
        updatedData['email'] = _emailController.text;
        updatedData['phone'] = _phoneController.text;
        updatedData['address'] = _addressController.text;
        updatedData['bio'] = _bioController.text;

        // S'assurer que le chemin d'asset est correctement enregistré dans les deux propriétés
        updatedData['profilePicture'] = _profileImagePath;
        updatedData['photoUrl'] = _profileImagePath; // Ajouter la même valeur pour photoUrl
        // Mettre à jour les préférences
        updatedData['preferences'] = Map<String, bool>.from(_preferences);

        // Appel à votre service pour mettre à jour les données
        final userService =
            UserService(); // Importez et initialisez votre service
        final userId =
            widget.userData['id']; // Assurez-vous que l'ID est disponible

        final success = await userService.createOrUpdateProfile(updatedData);

        if (success) {
          // Recharger les données fraîches depuis la base de données
          final updatedUser = await userService.getUserProfile(
            userId,
            forceRefresh: true,
          );

          // Retourner les données mises à jour à la page précédente
          Navigator.pop(context, updatedUser);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Échec de la mise à jour du profil')),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de l\'enregistrement: $e')),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Modifier le profil',
          style: GoogleFonts.montserrat(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.deepOrange,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveProfile,
            child: Text(
              'Enregistrer',
              style: GoogleFonts.montserrat(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: Colors.deepOrange),
              )
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProfileImageSection(),
                      const SizedBox(height: 24),
                      _buildPersonalInfoSection(),
                      const SizedBox(height: 24),
                      _buildBioSection(),
                      const SizedBox(height: 24),
                      _buildPreferencesSection(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildProfileImageSection() {
    return Center(
      child: Column(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 60,
                backgroundColor: Colors.grey[200],
                backgroundImage: _getProfileImage(),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _showImageSelectionDialog,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.deepOrange,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Choisir un avatar',
            style: GoogleFonts.montserrat(
              color: Colors.deepOrange,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalInfoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Informations personnelles',
          style: GoogleFonts.montserrat(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          controller: _nameController,
          label: 'Nom complet',
          icon: Icons.person,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Veuillez entrer votre nom';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _emailController,
          label: 'Email',
          icon: Icons.email,
          keyboardType: TextInputType.emailAddress,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Veuillez entrer votre email';
            }
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
              return 'Veuillez entrer un email valide';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _phoneController,
          label: 'Téléphone',
          icon: Icons.phone,
          keyboardType: TextInputType.phone,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Veuillez entrer votre numéro de téléphone';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),
        _buildTextField(
          controller: _addressController,
          label: 'Adresse',
          icon: Icons.location_on,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Veuillez entrer votre adresse';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildBioSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'À propos de moi',
          style: GoogleFonts.montserrat(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _bioController,
          maxLines: 5,
          decoration: InputDecoration(
            hintText: 'Partagez quelque chose sur vous...',
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.deepOrange),
            ),
            contentPadding: const EdgeInsets.all(16),
          ),
          style: GoogleFonts.montserrat(fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildPreferencesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mes préférences',
          style: GoogleFonts.montserrat(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildPreferenceChip('Bavard', Icons.chat_bubble_outline),
            _buildPreferenceChip('Non-fumeur', Icons.smoke_free),
            _buildPreferenceChip('Musique', Icons.music_note),
            _buildPreferenceChip('Animaux acceptés', Icons.pets),
          ],
        ),
      ],
    );
  }

  Widget _buildPreferenceChip(String label, IconData icon) {
    final bool isSelected = _preferences[label] ?? false;

    return FilterChip(
      selected: isSelected,
      selectedColor: Colors.deepOrange.withOpacity(0.2),
      backgroundColor: Colors.grey[200],
      checkmarkColor: Colors.deepOrange,
      avatar: Icon(
        icon,
        color: isSelected ? Colors.deepOrange : Colors.grey[600],
        size: 18,
      ),
      label: Text(
        label,
        style: GoogleFonts.montserrat(
          color: isSelected ? Colors.deepOrange : Colors.grey[800],
          fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
        ),
      ),
      onSelected: (bool selected) {
        setState(() {
          _preferences[label] = selected;
        });
      },
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.montserrat(color: Colors.grey[600]),
        prefixIcon: Icon(icon, color: Colors.deepOrange),
        filled: true,
        fillColor: Colors.grey[100],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.deepOrange),
        ),
        contentPadding: const EdgeInsets.all(16),
      ),
      style: GoogleFonts.montserrat(fontSize: 16),
    );
  }
}
