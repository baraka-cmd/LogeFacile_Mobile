import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/constants/app_colors.dart';

class AddListingReviewSheet extends StatefulWidget {
  const AddListingReviewSheet({
    super.key,
    required this.onSubmit,
    required this.isSubmitting,
    this.error,
  });

  final Future<bool> Function({
    required int rating,
    required String content,
    required String? title,
    required Map<String, int> optionalRatings,
    required List<String> imagePaths,
  })
  onSubmit;
  final bool isSubmitting;
  final String? error;

  @override
  State<AddListingReviewSheet> createState() => _AddListingReviewSheetState();
}

class _AddListingReviewSheetState extends State<AddListingReviewSheet> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _picker = ImagePicker();
  final Map<String, int> _ratings = {};
  final List<String> _photos = [];
  int _rating = 0;
  bool _showOptionalRatings = false;
  String? _validationError;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    final remaining = 5 - _photos.length;
    if (remaining <= 0) return;

    try {
      final selected = await _picker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 82,
      );
      if (!mounted || selected.isEmpty) return;
      setState(() {
        _photos.addAll(selected.take(remaining).map((photo) => photo.path));
        _validationError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _validationError = 'Impossible de sélectionner les photos. Réessayez.';
      });
    }
  }

  Future<void> _submit() async {
    if (widget.isSubmitting) return;
    if (_rating == 0 || _contentController.text.trim().length < 5) {
      setState(() {
        _validationError = _rating == 0
            ? 'Choisissez une note globale.'
            : 'Votre commentaire doit contenir au moins 5 caractères.';
      });
      return;
    }
    setState(() => _validationError = null);
    final success = await widget.onSubmit(
      rating: _rating,
      content: _contentController.text.trim(),
      title: _titleController.text.trim().isEmpty
          ? null
          : _titleController.text.trim(),
      optionalRatings: _ratings,
      imagePaths: _photos,
    );
    if (success && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Donner un avis sur ce logement',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Votre visite est vérifiée. Décrivez uniquement ce que vous avez constaté.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Votre expérience globale *',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          _StarSelector(
            value: _rating,
            onChanged: (value) => setState(() => _rating = value),
          ),
          const SizedBox(height: 12),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              title: const Text(
                'Évaluer les différents aspects (facultatif)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              initiallyExpanded: _showOptionalRatings,
              onExpansionChanged: (expanded) =>
                  setState(() => _showOptionalRatings = expanded),
              children: _ratingFields.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.value,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      _StarSelector(
                        compact: true,
                        value: _ratings[entry.key] ?? 0,
                        onChanged: (value) =>
                            setState(() => _ratings[entry.key] = value),
                      ),
                    ],
                  ),
                ),
              ).toList(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Titre (facultatif)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _contentController,
            minLines: 3,
            maxLines: 5,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'Votre commentaire *',
              hintText:
                  'Que pensez-vous de l’état du logement et de sa conformité à l’annonce ?',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _photos.length == 5 ? null : _pickPhotos,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text('Ajouter des photos (${_photos.length}/5)'),
          ),
          if (_photos.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 70,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) => Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        File(_photos[index]),
                        width: 70,
                        height: 70,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      child: GestureDetector(
                        onTap: () => setState(() => _photos.removeAt(index)),
                        child: const CircleAvatar(
                          radius: 11,
                          child: Icon(Icons.close, size: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_validationError != null) ...[
            const SizedBox(height: 10),
            Text(_validationError!, style: const TextStyle(color: AppColors.error)),
          ],
          if (widget.error != null) ...[
            const SizedBox(height: 10),
            Text(widget.error!, style: const TextStyle(color: AppColors.error)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: widget.isSubmitting ? null : _submit,
              child: widget.isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Publier mon avis'),
            ),
          ),
        ],
      ),
    ),
  );
}

const _ratingFields = {
  'condition_rating': 'État du logement',
  'listing_accuracy_rating': 'Conformité à l’annonce',
  'location_rating': 'Emplacement',
  'owner_behavior_rating': 'Accueil du propriétaire',
  'value_rating': 'Rapport qualité-prix',
};

class _StarSelector extends StatelessWidget {
  const _StarSelector({
    required this.value,
    required this.onChanged,
    this.compact = false,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      5,
      (index) => IconButton(
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        constraints: BoxConstraints.tightFor(
          width: compact ? 25 : 38,
          height: compact ? 30 : 42,
        ),
        onPressed: () => onChanged(index + 1),
        icon: Icon(
          index < value ? Icons.star_rounded : Icons.star_outline_rounded,
          size: compact ? 18 : 30,
          color: AppColors.ratingColor,
        ),
      ),
    ),
  );
}
