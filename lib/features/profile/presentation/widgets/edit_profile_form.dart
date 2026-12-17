// ============================================
// FORMULAIRE DE MODIFICATION DU PROFIL - PREMIUM
// ============================================
// Contient tous les champs avec validation
// complète. Design ShopPro.
// ============================================

import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../auth/presentation/widgets/auth_textfield.dart';

class EditProfileForm extends StatefulWidget {
  final TextEditingController firstNameController;
  final TextEditingController lastNameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController publicPhoneController;
  final TextEditingController countryController;
  final TextEditingController cityController;
  final TextEditingController addressController;
  final bool contactPhoneVisible;
  final ValueChanged<bool?>? onContactPhoneVisibleChanged;

  const EditProfileForm({
    super.key,
    required this.firstNameController,
    required this.lastNameController,
    required this.emailController,
    required this.phoneController,
    required this.publicPhoneController,
    required this.countryController,
    required this.cityController,
    required this.addressController,
    required this.contactPhoneVisible,
    this.onContactPhoneVisibleChanged,
  });

  @override
  State<EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<EditProfileForm> {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ============================================
        // SECTION : INFORMATIONS PERSONNELLES
        // ============================================
        const Text(
          'INFORMATIONS PERSONNELLES',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            letterSpacing: 1.5,
          ),
        ),

        const SizedBox(height: 15),

        // Prénom
        AuthTextField(
          controller: widget.firstNameController,
          label: 'Prénom',
          hint: 'Ex : Félix',
          icon: Icons.person_outline,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          validator: Validators.validateName,
        ),

        // Nom
        AuthTextField(
          controller: widget.lastNameController,
          label: 'Nom',
          hint: 'Ex : Baraka',
          icon: Icons.person_outline,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.next,
          validator: Validators.validateName,
        ),

        // Email (désactivé)
        AuthTextField(
          controller: widget.emailController,
          label: 'Adresse email',
          hint: 'exemple@email.com',
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          validator: Validators.validateEmail,
          enabled: false,
        ),

        // Téléphone
        AuthTextField(
          controller: widget.phoneController,
          label: 'Téléphone',
          hint: 'Ex : +243 99 000 00 00',
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          validator: (value) => value == null || value.trim().isEmpty
              ? null
              : Validators.validatePhone(value),
        ),

        AuthTextField(
          controller: widget.publicPhoneController,
          label: 'Téléphone public',
          hint: 'Ex : +243 99 000 00 00',
          icon: Icons.contact_phone_outlined,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          validator: (value) {
            final phone = value?.trim() ?? '';
            if (phone.isEmpty) {
              return widget.contactPhoneVisible
                  ? 'Le numéro public est requis pour être affiché.'
                  : null;
            }
            return Validators.validatePhone(phone);
          },
        ),

        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: widget.contactPhoneVisible,
          onChanged: widget.onContactPhoneVisibleChanged,
          title: const Text('Afficher ce numéro aux locataires'),
          subtitle: const Text(
            'Votre numéro privé reste masqué dans les réponses publiques.',
          ),
        ),

        const SizedBox(height: 25),

        // ============================================
        // SECTION : ADRESSE
        // ============================================
        const Text(
          'ADRESSE',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            letterSpacing: 1.5,
          ),
        ),

        const SizedBox(height: 15),

        // Pays
        AuthTextField(
          controller: widget.countryController,
          label: 'Pays',
          hint: 'Ex : RDC',
          icon: Icons.flag_outlined,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
        ),

        // Ville
        AuthTextField(
          controller: widget.cityController,
          label: 'Ville',
          hint: 'Ex : Goma',
          icon: Icons.location_city_outlined,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
        ),

        // Adresse complète
        AuthTextField(
          controller: widget.addressController,
          label: 'Adresse complète',
          hint: 'Ex : Katindo, Avenue du Port',
          icon: Icons.location_on_outlined,
          keyboardType: TextInputType.streetAddress,
          textInputAction: TextInputAction.next,
        ),

      ],
    );
  }
}
