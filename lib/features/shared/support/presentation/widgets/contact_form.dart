// ============================================
// FORMULAIRE DE CONTACT - VERSION PREMIUM
// ============================================
// Formulaire complet avec catégories, priorité
// et message. Design LogeFacile.
// ============================================

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../../core/constants/app_colors.dart';

class ContactForm extends StatefulWidget {
  final bool isLoading;
  final ValueChanged<Map<String, dynamic>>? onSubmit;

  const ContactForm({super.key, this.isLoading = false, this.onSubmit});

  @override
  State<ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<ContactForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  String _selectedCategory = 'listing_problem';
  String _selectedPriority = 'medium';
  String? _attachmentPath;
  String? _attachmentName;

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  // ============================================
  // SOUMISSION
  // ============================================

  void _handleSubmit() {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    widget.onSubmit?.call({
      'subject': _subjectController.text.trim(),
      'message': _messageController.text.trim(),
      'category': _selectedCategory,
      'priority': _selectedPriority,
      'attachment_path': _attachmentPath,
    });
  }

  Future<void> _pickAttachment() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (!mounted || file == null) return;

      final fileSize = await file.length();
      if (!mounted) return;
      if (fileSize > 2 * 1024 * 1024 || file.path == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'La photo doit être lisible et ne pas dépasser 2 Mo.',
            ),
          ),
        );
        return;
      }

      setState(() {
        _attachmentPath = file.path;
        _attachmentName = file.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de sélectionner cette pièce jointe.'),
        ),
      );
    }
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _fieldLabel(context, Icons.category_outlined, 'Catégorie'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: DropdownButtonFormField<String>(
              initialValue: _selectedCategory,
              isExpanded: true,
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(
                  value: 'listing_problem',
                  child: Text('Problème avec une annonce', overflow: TextOverflow.ellipsis),
                ),
                DropdownMenuItem(
                  value: 'fraud_suspicion',
                  child: Text('Suspicion d’arnaque', overflow: TextOverflow.ellipsis),
                ),
                DropdownMenuItem(
                  value: 'owner_problem',
                  child: Text(
                    'Problème avec un propriétaire ou un locataire',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                DropdownMenuItem(
                  value: 'account_problem',
                  child: Text('Problème avec mon compte', overflow: TextOverflow.ellipsis),
                ),
                DropdownMenuItem(
                  value: 'visit_problem',
                  child: Text('Problème concernant une visite', overflow: TextOverflow.ellipsis),
                ),
                DropdownMenuItem(
                  value: 'favorite_problem',
                  child: Text('Problème avec les favoris', overflow: TextOverflow.ellipsis),
                ),
                DropdownMenuItem(
                  value: 'technical_problem',
                  child: Text('Problème technique', overflow: TextOverflow.ellipsis),
                ),
                DropdownMenuItem(
                  value: 'other',
                  child: Text('Autre', overflow: TextOverflow.ellipsis),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value ?? 'listing_problem';
                });
              },
              dropdownColor: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
          ),

          const SizedBox(height: 18),

          _fieldLabel(context, Icons.flag_outlined, 'Priorité'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _buildPriorityChip('low', 'Basse'),
              _buildPriorityChip('medium', 'Moyenne'),
              _buildPriorityChip('high', 'Haute'),
              _buildPriorityChip('urgent', 'Urgente'),
            ],
          ),

          const SizedBox(height: 18),

          _fieldLabel(context, Icons.short_text_rounded, 'Sujet'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _subjectController,
            maxLength: 255,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Le sujet est obligatoire';
              }
              return null;
            },
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: 'Résumé de votre problème...',
              prefixIcon: const Icon(Icons.edit_note_rounded),
              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant.withValues(alpha: .7),
              ),
              filled: true,
              fillColor: colors.surface,
              counterText: '',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: colors.primary, width: 1.5),
              ),
            ),
          ),

          const SizedBox(height: 18),

          _fieldLabel(context, Icons.chat_bubble_outline_rounded, 'Message'),
          const SizedBox(height: 8),
          TextFormField(
            controller: _messageController,
            maxLines: 5,
            maxLength: 2000,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Le message est obligatoire';
              }
              if (value.trim().length < 10) {
                return 'Le message doit contenir au moins 10 caractères';
              }
              return null;
            },
            style: theme.textTheme.bodyMedium,
            decoration: InputDecoration(
              hintText: 'Expliquez-nous votre problème...',
              alignLabelWithHint: true,
              hintStyle: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant.withValues(alpha: .7),
              ),
              filled: true,
              fillColor: colors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide(color: colors.primary, width: 1.5),
              ),
            ),
          ),

          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: widget.isLoading ? null : _pickAttachment,
            icon: const Icon(Icons.attach_file),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            label: Text(
              _attachmentName ?? 'Ajouter une photo (facultatif, 2 Mo max)',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (_attachmentName != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: widget.isLoading
                    ? null
                    : () => setState(() {
                        _attachmentPath = null;
                        _attachmentName = null;
                      }),
                icon: const Icon(Icons.close, size: 16),
                label: const Text('Retirer la pièce jointe'),
              ),
            ),

          const SizedBox(height: 20),

          // ============================================
          // BOUTON ENVOYER
          // ============================================
          ElevatedButton(
            onPressed: widget.isLoading ? null : _handleSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: colors.onPrimary,
              minimumSize: const Size(double.infinity, 55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
              shadowColor: AppColors.primary.withValues(alpha: 0.3),
              disabledBackgroundColor: AppColors.borderColor,
            ),
            child: widget.isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'ENVOYER LE MESSAGE',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ============================================
  // CHIP DE PRIORITÉ
  // ============================================

  Widget _buildPriorityChip(String value, String label) {
    final isSelected = _selectedPriority == value;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPriority = value;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : colors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? colors.primary : colors.outlineVariant,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? colors.onPrimary : colors.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(BuildContext context, IconData icon, String label) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        Icon(icon, size: 17, color: colors.primary),
        const SizedBox(width: 7),
        Text(
          label,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
