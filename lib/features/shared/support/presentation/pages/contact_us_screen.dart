// ============================================
// ÉCRAN CONTACT - VERSION PREMIUM
// ============================================
// Formulaire de contact avec catégories,
// commande liée et message. Design LogeFacile.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../account/preferences/presentation/widgets/settings_ui.dart';
import '../providers/support_provider.dart';
import '../widgets/contact_form.dart';

class ContactUsScreen extends StatefulWidget {
  const ContactUsScreen({super.key});

  @override
  State<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(title: const Text('Nous contacter')),
      body: Consumer<SupportProvider>(
        builder: (context, provider, child) {
          if (!context.watch<AuthProvider>().isAuthenticated) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline, size: 42),
                    const SizedBox(height: 12),
                    const Text(
                      'Connectez-vous pour envoyer une demande d’assistance.',
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed('/login'),
                      child: const Text('Se connecter'),
                    ),
                  ],
                ),
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SettingsIntroCard(
                  icon: Icons.support_agent_rounded,
                  title: 'Comment pouvons-nous vous aider ?',
                  description:
                      'Décrivez votre demande et notre équipe vous répondra dès que possible.',
                ),
                const SizedBox(height: 18),
                ContactForm(
                  isLoading: provider.isCreating,
                  onSubmit: (data) async {
                    final supportProvider = provider;
                    final success = await supportProvider.createTicket(
                      subject: data['subject'] as String,
                      description: data['message'] as String,
                      category: data['category'] as String,
                      priority: data['priority'] as String,
                      attachmentPath: data['attachment_path'] as String?,
                    );

                    if (!context.mounted) return;
                    if (success != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Message envoyé avec succès !',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                            ),
                          ),
                          backgroundColor: AppColors.success,
                          behavior: SnackBarBehavior.floating,
                          margin: EdgeInsets.all(20),
                          duration: Duration(seconds: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                      );
                      Navigator.of(context).pop();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            supportProvider.errorMessage ??
                                'Erreur lors de l\'envoi',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 13,
                            ),
                          ),
                          backgroundColor: AppColors.error,
                          behavior: SnackBarBehavior.floating,
                          margin: const EdgeInsets.all(20),
                          duration: const Duration(seconds: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                      );
                    }
                  },
                ),

                const SizedBox(height: 16),
                SettingsInfoBanner(
                  icon: Icons.verified_user_outlined,
                  message:
                      'Les coordonnées officielles sont affichées dans À propos lorsqu’elles ont été vérifiées et publiées. Pour obtenir de l’aide, envoyez votre demande depuis ce formulaire.',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
