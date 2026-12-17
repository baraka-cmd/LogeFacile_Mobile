import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/listing.dart';
import '../providers/listing_provider.dart';

class ListingFormScreen extends StatefulWidget {
  final Listing? listing;

  const ListingFormScreen({super.key, this.listing});

  @override
  State<ListingFormScreen> createState() => _ListingFormScreenState();
}

class _ListingFormScreenState extends State<ListingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _neighborhood = TextEditingController();
  final _province = TextEditingController();
  final _city = TextEditingController();
  final _territory = TextEditingController();
  final _commune = TextEditingController();
  final _rent = TextEditingController();
  final _bedrooms = TextEditingController();
  final _description = TextEditingController();
  final _picker = ImagePicker();
  final List<File> _newPhotos = [];
  List<ListingPhoto> _existingPhotos = [];
  Listing? _savedListing;
  String _propertyType = Listing.propertyTypes.first;
  String _currency = 'USD';
  double? _originalRent;
  String _originalCurrency = 'USD';
  int _step = 0;
  bool _loadingListing = false;
  bool _uploadingPhotos = false;
  bool _publishing = false;
  double _uploadProgress = 0;
  String? _photoError;

  static const _steps = [
    'Informations',
    'Localisation',
    'Loyer',
    'Photos',
    'Récapitulatif',
  ];

  @override
  void initState() {
    super.initState();
    _savedListing = widget.listing;
    if (widget.listing != null) {
      _fillForm(widget.listing!);
      _loadingListing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadListing());
    }
  }

  void _fillForm(Listing listing) {
    _title.text = listing.title;
    _propertyType = listing.propertyType;
    _neighborhood.text = listing.neighborhood;
    _province.text = listing.province ?? '';
    _city.text = listing.city ?? '';
    _territory.text = listing.territory ?? '';
    _commune.text = listing.commune ?? '';
    _rent.text = listing.monthlyRent > 0
        ? listing.monthlyRent.toStringAsFixed(0)
        : '';
    _bedrooms.text = listing.bedrooms.toString();
    _description.text = listing.description;
    _currency = listing.currency;
    _originalRent = listing.monthlyRent;
    _originalCurrency = listing.currency;
    _existingPhotos = List.of(listing.photos);
  }

  Future<void> _loadListing() async {
    final listing = await context.read<ListingProvider>().getById(
      widget.listing!.id,
    );
    if (!mounted) return;
    setState(() {
      _loadingListing = false;
      if (listing != null) {
        _savedListing = listing;
        _fillForm(listing);
      }
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _neighborhood.dispose();
    _province.dispose();
    _city.dispose();
    _territory.dispose();
    _commune.dispose();
    _rent.dispose();
    _bedrooms.dispose();
    _description.dispose();
    super.dispose();
  }

  bool _validateCurrentStep() => _formKey.currentState?.validate() ?? false;

  Map<String, dynamic> _payload() => {
    'title': _title.text.trim(),
    'property_type': _propertyType,
    'neighborhood': _neighborhood.text.trim(),
    'province': _province.text.trim().isEmpty ? null : _province.text.trim(),
    'city': _city.text.trim().isEmpty ? null : _city.text.trim(),
    'territory': _territory.text.trim().isEmpty ? null : _territory.text.trim(),
    'commune': _commune.text.trim().isEmpty ? null : _commune.text.trim(),
    'monthly_rent': double.parse(_rent.text.trim().replaceAll(',', '.')),
    'currency': _currency,
    'bedrooms': int.parse(_bedrooms.text.trim()),
    'description': _description.text.trim(),
  };

  Future<Listing?> _persistDraft() async {
    final provider = context.read<ListingProvider>();
    final saved = _savedListing == null
        ? await provider.create(_payload())
        : await provider.update(_savedListing!.id, _payload());
    if (!mounted || saved == null) return null;
    setState(() => _savedListing = saved);
    return saved;
  }

  Future<void> _continue() async {
    if (!_validateCurrentStep()) return;
    if (_step == 2) {
      final saved = await _persistDraft();
      if (!mounted || saved == null) return;
    }
    if (_step == 3) {
      await _uploadSelectedPhotos();
      if (!mounted || _photoError != null) return;
    }
    if (_step < _steps.length - 1) {
      setState(() => _step++);
    }
  }

  Future<void> _back() async {
    if (_step == 0) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _step--);
  }

  Future<void> _pickGalleryPhotos() async {
    final room = 8 - _existingPhotos.length - _newPhotos.length;
    if (room <= 0) {
      setState(() => _photoError = 'Maximum 8 photos par annonce.');
      return;
    }
    final photos = await _picker.pickMultiImage(
      imageQuality: 82,
      maxWidth: 1600,
      limit: room,
    );
    if (!mounted || photos.isEmpty) return;
    setState(() {
      _newPhotos.addAll(photos.take(room).map((photo) => File(photo.path)));
      _photoError = null;
    });
  }

  Future<void> _takePhoto() async {
    if (_existingPhotos.length + _newPhotos.length >= 8) {
      setState(() => _photoError = 'Maximum 8 photos par annonce.');
      return;
    }
    final photo = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 82,
      maxWidth: 1600,
    );
    if (!mounted || photo == null) return;
    setState(() {
      _newPhotos.add(File(photo.path));
      _photoError = null;
    });
  }

  Future<void> _uploadSelectedPhotos() async {
    final listing = _savedListing;
    if (listing == null || _newPhotos.isEmpty) return;
    setState(() {
      _uploadingPhotos = true;
      _uploadProgress = 0;
      _photoError = null;
    });
    final files = List<File>.of(_newPhotos);
    for (var index = 0; index < files.length; index++) {
      final uploaded = await context.read<ListingProvider>().uploadPhoto(
        listing.id,
        files[index],
        onProgress: (progress) {
          if (mounted) {
            setState(() => _uploadProgress = (index + progress) / files.length);
          }
        },
      );
      if (!mounted) return;
      if (uploaded == null) {
        setState(() {
          _photoError =
              context.read<ListingProvider>().error ??
              'Impossible d’envoyer la photo.';
          _uploadingPhotos = false;
        });
        return;
      }
      setState(() {
        _savedListing = uploaded;
        _existingPhotos = List.of(uploaded.photos);
        _newPhotos.remove(files[index]);
      });
    }
    if (mounted) {
      setState(() {
        _uploadingPhotos = false;
        _uploadProgress = 1;
      });
    }
  }

  Future<void> _saveDraft() async {
    if (!_validateAllFields()) {
      setState(() => _step = _firstInvalidStep());
      return;
    }
    if (!await _confirmRentChange() || !mounted) return;
    final listing = await _persistDraft();
    if (!mounted || listing == null) return;
    await _uploadSelectedPhotos();
    if (!mounted || _photoError != null) return;
    Navigator.of(context).pop();
  }

  Future<void> _publish() async {
    if (!_validateAllFields()) {
      setState(() => _step = _firstInvalidStep());
      return;
    }
    if (!await _confirmRentChange() || !mounted) return;
    final listing = await _persistDraft();
    if (!mounted || listing == null) return;
    await _uploadSelectedPhotos();
    if (!mounted || _photoError != null) return;
    final current = _savedListing;
    if (current == null || current.galleryUrls.isEmpty) {
      setState(() {
        _step = 3;
        _photoError = 'Ajoutez au moins une photo avant la publication.';
      });
      return;
    }
    setState(() => _publishing = true);
    final published = await context.read<ListingProvider>().publish(current.id);
    if (!mounted) return;
    setState(() => _publishing = false);
    if (!published) {
      final error = context.read<ListingProvider>().error;
      setState(() {
        _step = 4;
        _photoError = error ?? 'La publication a échoué.';
      });
      return;
    }
    Navigator.of(context).pop();
  }

  Future<bool> _confirmRentChange() async {
    if (widget.listing?.isPublished != true || _originalRent == null) {
      return true;
    }
    final nextRent = double.parse(_rent.text.trim().replaceAll(',', '.'));
    if (nextRent == _originalRent && _currency == _originalCurrency) {
      return true;
    }
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Confirmer la modification du loyer'),
            content: Text(
              'Loyer actuel : ${_originalRent!.toStringAsFixed(0)} $_originalCurrency / mois\n'
              'Nouveau loyer : ${nextRent.toStringAsFixed(0)} $_currency / mois\n\n'
              'Cette annonce a déjà pu être consultée et mise en favoris.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Revoir'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Confirmer le loyer'),
              ),
            ],
          ),
        ) ??
        false;
  }

  bool _validateAllFields() {
    final titleValid = _title.text.trim().length >= 5;
    final neighborhoodValid = _neighborhood.text.trim().length >= 2;
    final rent = double.tryParse(_rent.text.trim().replaceAll(',', '.'));
    final bedrooms = int.tryParse(_bedrooms.text.trim());
    return titleValid &&
        neighborhoodValid &&
        rent != null &&
        rent > 0 &&
        bedrooms != null &&
        bedrooms >= 0 &&
        _description.text.trim().length >= 10;
  }

  int _firstInvalidStep() {
    if (_title.text.trim().length < 5 || _description.text.trim().length < 10) {
      return 0;
    }
    if (_neighborhood.text.trim().length < 2) return 1;
    return 2;
  }

  Future<void> _removeExistingPhoto(ListingPhoto photo) async {
    final photoId = photo.id;
    final listing = _savedListing;
    if (photoId == null || listing == null) return;
    final updated = await context.read<ListingProvider>().deletePhoto(
      listing.id,
      photoId,
    );
    if (!mounted) return;
    if (updated == null) {
      setState(
        () => _photoError =
            context.read<ListingProvider>().error ??
            'Impossible de supprimer cette photo.',
      );
      return;
    }
    setState(() {
      _savedListing = updated;
      _existingPhotos = List.of(updated.photos);
      _photoError = null;
    });
  }

  Future<void> _makeCover(ListingPhoto photo) async {
    final id = photo.id;
    final listing = _savedListing;
    if (id == null || listing == null || photo == _existingPhotos.first) return;
    final ids = _existingPhotos.map((item) => item.id!).toList();
    ids
      ..remove(id)
      ..insert(0, id);
    final updated = await context.read<ListingProvider>().reorderPhotos(
      listing.id,
      ids,
    );
    if (!mounted) return;
    if (updated == null) {
      setState(
        () => _photoError =
            context.read<ListingProvider>().error ??
            'Impossible de modifier la photo de couverture.',
      );
      return;
    }
    setState(() {
      _savedListing = updated;
      _existingPhotos = List.of(updated.photos);
    });
  }

  void _makeLocalCover(int index) {
    if (index == 0) return;
    setState(() {
      final photo = _newPhotos.removeAt(index);
      _newPhotos.insert(0, photo);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ListingProvider>();
    final busy = provider.saving || _uploadingPhotos || _publishing;

    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceAlt,
        leading: IconButton(
          onPressed: busy ? null : _back,
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          widget.listing == null ? 'Ajouter un logement' : 'Modifier l’annonce',
        ),
      ),
      body: _loadingListing
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: Column(
                children: [
                  _buildStepHeader(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: AppColors.borderColor),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryDark.withValues(
                                  alpha: .035,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _stepTitle,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                    ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                _stepDescription,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.5,
                                    ),
                              ),
                              const SizedBox(height: 22),
                              _buildStepContent(provider),
                            ],
                          ),
                        ),
                        if (provider.error != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: AppColors.errorLight,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppColors.error.withValues(alpha: .25),
                              ),
                            ),
                            child: Text(
                              provider.error!,
                              style: const TextStyle(
                                color: AppColors.errorDark,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _buildFooter(provider, busy),
                ],
              ),
            ),
    );
  }

  String get _stepTitle => switch (_step) {
    0 => 'Présentez votre logement',
    1 => 'Où se trouve-t-il ?',
    2 => 'Loyer et caractéristiques',
    3 => 'Ajoutez de belles photos',
    _ => 'Vérifiez votre annonce',
  };

  String get _stepDescription => switch (_step) {
    0 =>
      'Un titre précis et une description honnête aident les locataires à se projeter.',
    1 =>
      'Précisez la province, la ville ou le territoire, la commune et le quartier. Les champs administratifs peuvent rester vides si vous ne les connaissez pas.',
    2 => 'Renseignez le loyer mensuel, la devise et le nombre de chambres.',
    3 =>
      'Ajoutez jusqu’à 8 photos récentes. La première photo est la couverture.',
    _ => 'Relisez les informations avant d’enregistrer ou de publier.',
  };

  Widget _buildStepHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  '${_step + 1}',
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _steps[_step],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                'Étape ${_step + 1}/${_steps.length}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: (_step + 1) / _steps.length,
              minHeight: 6,
              backgroundColor: AppColors.surface,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: List.generate(_steps.length, (index) {
              final complete = index < _step;
              final active = index == _step;
              return Expanded(
                child: InkWell(
                  onTap: complete ? () => setState(() => _step = index) : null,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          complete ? Icons.check_circle : Icons.circle,
                          size: 10,
                          color: active || complete
                              ? AppColors.primary
                              : AppColors.borderColorDark,
                        ),
                        if (active) ...[
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              _steps[index],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 9,
                                color: AppColors.primaryDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent(ListingProvider provider) => switch (_step) {
    0 => _buildInformationFields(provider),
    1 => _buildLocationFields(provider),
    2 => _buildRentFields(provider),
    3 => _buildPhotoFields(),
    _ => _buildSummary(),
  };

  Widget _buildInformationFields(ListingProvider provider) => Column(
    children: [
      _textField(
        _title,
        'Titre de l’annonce',
        hint: 'Ex. : Maison lumineuse de 2 chambres à Himbi',
        errorText: provider.fieldErrors['title'],
        validator: (value) => value == null || value.trim().length < 5
            ? 'Minimum 5 caractères'
            : null,
      ),
      const SizedBox(height: 14),
      DropdownButtonFormField<String>(
        initialValue: _propertyType,
        decoration: InputDecoration(
          labelText: 'Type de logement',
          errorText: provider.fieldErrors['property_type'],
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.borderColor),
          ),
        ),
        items: Listing.propertyTypes
            .map(
              (type) => DropdownMenuItem(
                value: type,
                child: Text(Listing.propertyTypeName(type)),
              ),
            )
            .toList(),
        onChanged: (value) {
          if (value != null) setState(() => _propertyType = value);
        },
      ),
      const SizedBox(height: 14),
      _textField(
        _description,
        'Description du logement',
        hint: 'Décrivez les pièces, l’état et les atouts du logement…',
        maxLines: 6,
        errorText: provider.fieldErrors['description'],
        validator: (value) => value == null || value.trim().length < 10
            ? 'Minimum 10 caractères'
            : null,
      ),
    ],
  );

  Widget _buildLocationFields(ListingProvider provider) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _textField(
        _province,
        'Province',
        hint: 'Ex. : Nord-Kivu',
        errorText: provider.fieldErrors['province'],
      ),
      const SizedBox(height: 12),
      _textField(
        _city,
        'Ville (facultatif)',
        hint: 'Ex. : Goma',
        errorText: provider.fieldErrors['city'],
      ),
      const SizedBox(height: 12),
      _textField(
        _territory,
        'Territoire (facultatif)',
        hint: 'Ex. : Nyiragongo',
        errorText: provider.fieldErrors['territory'],
      ),
      const SizedBox(height: 12),
      _textField(
        _commune,
        'Commune (facultatif)',
        hint: 'Ex. : Goma',
        errorText: provider.fieldErrors['commune'],
      ),
      const SizedBox(height: 12),
      _textField(
        _neighborhood,
        'Quartier',
        hint: 'Ex. : Himbi',
        errorText: provider.fieldErrors['neighborhood'],
        validator: (value) =>
            value == null || value.trim().length < 2 ? 'Quartier requis' : null,
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.privacy_tip_outlined, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'La localisation administrative peut apparaître sur la fiche publique. N’ajoutez jamais de numéro de porte ni d’adresse exacte.',
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _buildRentFields(ListingProvider provider) => Column(
    children: [
      Row(
        children: [
          Expanded(
            child: _textField(
              _rent,
              'Loyer mensuel',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              errorText: provider.fieldErrors['monthly_rent'],
              validator: (value) {
                final amount = double.tryParse(
                  (value ?? '').trim().replaceAll(',', '.'),
                );
                return amount == null || amount <= 0 ? 'Loyer invalide' : null;
              },
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 112,
            child: DropdownButtonFormField<String>(
              initialValue: _currency,
              decoration: const InputDecoration(
                labelText: 'Devise',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'USD', child: Text('USD')),
                DropdownMenuItem(value: 'CDF', child: Text('CDF')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _currency = value);
              },
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      _textField(
        _bedrooms,
        'Nombre de chambres',
        keyboardType: TextInputType.number,
        errorText: provider.fieldErrors['bedrooms'],
        validator: (value) {
          final count = int.tryParse(value?.trim() ?? '');
          return count == null || count < 0 ? 'Nombre invalide' : null;
        },
      ),
    ],
  );

  Widget _buildPhotoFields() {
    final totalPhotos = _existingPhotos.length + _newPhotos.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickGalleryPhotos,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Choisir des photos'),
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
              child: IconButton(
                tooltip: 'Prendre une photo',
                onPressed: _takePhoto,
                icon: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Galerie du logement',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: totalPhotos > 0
                    ? AppColors.primarySoft
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$totalPhotos / 8 photos',
                style: TextStyle(
                  color: totalPhotos > 0
                      ? AppColors.primaryDark
                      : AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_existingPhotos.isNotEmpty || _newPhotos.isNotEmpty)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.12,
            children: [
              ..._existingPhotos.map(_existingPhotoTile),
              ..._newPhotos.asMap().entries.map(
                (entry) => _newPhotoTile(entry.key, entry.value),
              ),
            ],
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 38,
                  color: AppColors.primary,
                ),
                SizedBox(height: 10),
                Text(
                  'Montrez votre logement sous son meilleur jour',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Ajoutez des photos nettes et récentes. La première sera la couverture.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        if (_photoError != null) ...[
          const SizedBox(height: 12),
          Text(
            _photoError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        if (_uploadingPhotos) ...[
          const SizedBox(height: 16),
          LinearProgressIndicator(value: _uploadProgress),
          const SizedBox(height: 6),
          Text('Envoi des photos… ${(_uploadProgress * 100).round()} %'),
        ],
      ],
    );
  }

  Widget _existingPhotoTile(ListingPhoto photo) {
    final isCover =
        _existingPhotos.isNotEmpty && _existingPhotos.first.id == photo.id;
    return _PhotoTile(
      key: ValueKey('saved-${photo.id}'),
      image: Image.network(
        photo.url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
      ),
      isCover: isCover,
      onMakeCover: isCover ? null : () => _makeCover(photo),
      onRemove: () => _removeExistingPhoto(photo),
    );
  }

  Widget _newPhotoTile(int index, File file) => _PhotoTile(
    key: ValueKey('new-${file.path}'),
    image: Image.file(file, fit: BoxFit.cover),
    isCover: _existingPhotos.isEmpty && index == 0,
    onMakeCover: _existingPhotos.isNotEmpty || index == 0
        ? null
        : () => _makeLocalCover(index),
    onRemove: () => setState(() => _newPhotos.remove(file)),
  );

  Widget _buildSummary() {
    final allPhotos = _existingPhotos.length + _newPhotos.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _summaryCard(
          title: 'Informations',
          onEdit: () => setState(() => _step = 0),
          children: [
            _summaryLine('Titre', _title.text.trim()),
            _summaryLine('Type', Listing.propertyTypeName(_propertyType)),
            _summaryLine('Description', _description.text.trim()),
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Localisation',
          onEdit: () => setState(() => _step = 1),
          children: [
            if (_province.text.trim().isNotEmpty)
              _summaryLine('Province', _province.text.trim()),
            if (_city.text.trim().isNotEmpty)
              _summaryLine('Ville', _city.text.trim()),
            if (_territory.text.trim().isNotEmpty)
              _summaryLine('Territoire', _territory.text.trim()),
            if (_commune.text.trim().isNotEmpty)
              _summaryLine('Commune', _commune.text.trim()),
            _summaryLine('Quartier', _neighborhood.text.trim()),
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Loyer et caractéristiques',
          onEdit: () => setState(() => _step = 2),
          children: [
            _summaryLine(
              'Loyer mensuel',
              '${_rent.text.trim()} $_currency / mois',
            ),
            _summaryLine('Chambres', _bedrooms.text.trim()),
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Photos',
          onEdit: () => setState(() => _step = 3),
          children: [
            _summaryLine(
              'Galerie',
              '$allPhotos photo${allPhotos == 1 ? '' : 's'}',
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (widget.listing?.isPublished == true)
          const Text('Les modifications seront appliquées à l’annonce publiée.')
        else
          const Text(
            'Enregistrer comme brouillon ne rend pas le logement visible aux locataires.',
          ),
        if (_photoError != null) ...[
          const SizedBox(height: 10),
          Text(
            _photoError!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
      ],
    );
  }

  Widget _summaryCard({
    required String title,
    required VoidCallback onEdit,
    required List<Widget> children,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: const BorderSide(color: AppColors.borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(onPressed: onEdit, child: const Text('Modifier')),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _summaryLine(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(child: Text(value.isEmpty ? 'À compléter' : value)),
      ],
    ),
  );

  Widget _buildFooter(ListingProvider provider, bool busy) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: AppColors.borderColor)),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: _step == _steps.length - 1
            ? Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : _saveDraft,
                      child: Text(
                        _savedListing?.isPublished == true
                            ? 'Enregistrer les modifications'
                            : 'Enregistrer brouillon',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: busy || _savedListing?.isPublished == true
                          ? null
                          : _publish,
                      child: _publishing
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Publier'),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  if (_step > 0)
                    TextButton(
                      onPressed: busy ? null : _back,
                      child: const Text('Retour'),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: busy ? null : _continue,
                    child: provider.saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Continuer'),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    String? hint,
    String? errorText,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: errorText,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.fromLTRB(14, 17, 14, 17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    super.key,
    required this.image,
    required this.isCover,
    required this.onMakeCover,
    required this.onRemove,
  });

  final Widget image;
  final bool isCover;
  final VoidCallback? onMakeCover;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: Stack(
      fit: StackFit.expand,
      children: [
        image,
        Positioned(
          left: 7,
          top: 7,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isCover ? AppColors.primary : Colors.black54,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isCover ? 'Couverture' : 'Photo',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Positioned(
          right: 4,
          top: 4,
          child: IconButton.filledTonal(
            tooltip: 'Supprimer la photo',
            onPressed: onRemove,
            icon: const Icon(Icons.close, size: 18),
          ),
        ),
        if (onMakeCover != null)
          Positioned(
            left: 4,
            bottom: 4,
            child: IconButton.filledTonal(
              tooltip: 'Définir comme couverture',
              onPressed: onMakeCover,
              icon: const Icon(Icons.star_outline, size: 18),
            ),
          ),
      ],
    ),
  );
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: const Center(child: Icon(Icons.broken_image_outlined)),
  );
}
