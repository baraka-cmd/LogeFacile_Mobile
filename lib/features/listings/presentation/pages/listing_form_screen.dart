// ignore_for_file: deprecated_member_use

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../legal/data/repositories/app_about_repository_impl.dart';
import '../../../legal/domain/entities/app_about.dart';
import '../../domain/entities/listing.dart';
import '../providers/listing_provider.dart';
import '../state/listing_form_state.dart';

class ListingFormScreen extends StatefulWidget {
  final Listing? listing;

  const ListingFormScreen({super.key, this.listing});

  @override
  State<ListingFormScreen> createState() => _ListingFormScreenState();
}

class _ListingFormScreenState extends State<ListingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ListingFormState _formState = ListingFormState();
  final _picker = ImagePicker();
  Listing? _savedListing;

  TextEditingController get _title => _formState.title;
  TextEditingController get _neighborhood => _formState.neighborhood;
  TextEditingController get _rent => _formState.rent;
  TextEditingController get _bedrooms => _formState.bedrooms;
  TextEditingController get _description => _formState.description;
  List<File> get _newPhotos => _formState.newPhotos;
  List<ListingPhoto> get _existingPhotos => _formState.existingPhotos;
  set _existingPhotos(List<ListingPhoto> photos) =>
      _formState.existingPhotos = photos;
  String? get _propertyType => _formState.propertyType;
  set _propertyType(String? value) => _formState.propertyType = value;
  String get _currency => _formState.currency;
  set _currency(String value) => _formState.currency = value;
  double? get _originalRent => _formState.originalRent;
  String get _originalCurrency => _formState.originalCurrency;
  int _step = 0;
  bool _loadingListing = false;
  bool _uploadingPhotos = false;
  bool _publishing = false;
  double _uploadProgress = 0;
  String? _photoError;
  AppRealEstateConfig _realEstateConfig = const AppRealEstateConfig();

  static const _steps = [
    'Informations générales',
    'Localisation',
    'Caractéristiques',
    'Loyer et conditions',
    'Galerie photos',
    'Aperçu et publication',
  ];
  static const _stepLabels = [
    'Infos',
    'Lieu',
    'Pièces',
    'Loyer',
    'Photos',
    'Aperçu',
  ];
  static const _stepIcons = [
    Icons.edit_note_outlined,
    Icons.location_on_outlined,
    Icons.bedroom_parent_outlined,
    Icons.payments_outlined,
    Icons.photo_library_outlined,
    Icons.fact_check_outlined,
  ];

  @override
  void initState() {
    super.initState();
    _savedListing = widget.listing;
    _loadPlatformConfiguration();
    if (widget.listing != null) {
      _fillForm(widget.listing!);
      _loadingListing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadListing());
    }
  }

  void _fillForm(Listing listing) {
    _formState.fillFromListing(listing);
  }

  Future<void> _loadPlatformConfiguration() async {
    try {
      final about = await AppAboutRepositoryImpl().getAbout();
      if (!mounted) return;
      setState(() => _realEstateConfig = about.realEstate);
      _applyPlatformConfiguration();
    } catch (_) {
      // Le backend reste l'autorité et appliquera toujours ses propres règles.
    }
  }

  void _applyPlatformConfiguration() {
    _formState.applyConfiguration(
      maxListingImages: _realEstateConfig.maxListingImages,
      maxImageSizeKb: _realEstateConfig.maxImageSizeKb,
      minimumTitleLength: _realEstateConfig.minimumTitleLength,
      minimumDescriptionLength: _realEstateConfig.minimumDescriptionLength,
      requirePhotoForPublication: _realEstateConfig.requirePhotoForPublication,
      allowedCurrencies: _realEstateConfig.allowedCurrencies,
      defaultCurrency: _realEstateConfig.defaultCurrency,
      preserveCurrentCurrency: _savedListing != null,
    );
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
        _applyPlatformConfiguration();
      }
    });
  }

  @override
  void dispose() {
    _formState.dispose();
    super.dispose();
  }

  bool _validateCurrentStep() => _formKey.currentState?.validate() ?? false;

  Map<String, dynamic> _payload() => _formState.toPayload();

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
    if (_step == 3) {
      final saved = await _persistDraft();
      if (!mounted || saved == null) return;
    }
    if (_step == 4) {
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
    final remaining =
        _formState.maxPhotos - _existingPhotos.length - _newPhotos.length;
    if (remaining <= 0) {
      _showPhotoLimitMessage();
      return;
    }

    final photos = await _picker.pickMultiImage(
      imageQuality: 82,
      maxWidth: 1600,
    );
    if (!mounted || photos.isEmpty) return;
    var omittedCount = 0;
    setState(() {
      omittedCount = _formState.addPhotos(
        photos.map((photo) => File(photo.path)),
      );
      _photoError = null;
    });
    if (omittedCount > 0) _showPhotoLimitMessage();
  }

  Future<void> _takePhoto() async {
    if (_existingPhotos.length + _newPhotos.length >=
        _formState.maxPhotos) {
      _showPhotoLimitMessage();
      return;
    }
    final photo = await _picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 82,
      maxWidth: 1600,
    );
    if (!mounted || photo == null) return;
    setState(() {
      _formState.addPhotos([File(photo.path)]);
      _photoError = null;
    });
  }

  void _showPhotoLimitMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Vous pouvez ajouter jusqu’à ${_formState.maxPhotos} photos.')),
    );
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
      final sizeBytes = await files[index].length();
      final maxBytes = _formState.maxImageSizeKb * 1024;
      if (sizeBytes > maxBytes) {
        if (!mounted) return;
        setState(() {
          _photoError = 'Chaque photo doit faire au maximum ${_formState.maxImageSizeKb} Ko.';
          _uploadingPhotos = false;
        });
        return;
      }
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
    if (!await _confirmRentChange() || !mounted) return;
    // Saving edits must not silently change the publication lifecycle.
    // The owner can explicitly move a published listing back to draft
    // from the contextual actions on the "Mes annonces" screen.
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
    if (current == null || (_formState.requirePhotoForPublication && current.galleryUrls.isEmpty)) {
      setState(() {
        _step = 4;
        _photoError = 'Ajoutez une photo principale avant la publication.';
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
        _step = 5;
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
    final nextRent = double.tryParse(_rent.text.trim().replaceAll(',', '.'));
    if (nextRent == null) return true;
    if (nextRent == _originalRent && _currency == _originalCurrency) {
      return true;
    }
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('Confirmer la modification du loyer'),
            content: Text(
              'Loyer actuel : ${_originalRent!.toStringAsFixed(2)} $_originalCurrency / mois\n'
              'Nouveau loyer : ${nextRent.toStringAsFixed(2)} $_currency / mois\n\n'
              'Cette annonce a déjà pu être consultée et mise en favoris.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text('Revoir'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text('Confirmer le loyer'),
              ),
            ],
          ),
        ) ??
        false;
  }

  bool _validateAllFields() {
    final titleValid = _title.text.trim().length >= _formState.minimumTitleLength;
    final propertyTypeValid = _propertyType != null;
    final neighborhoodValid = _neighborhood.text.trim().length >= 2;
    final rent = double.tryParse(_rent.text.trim().replaceAll(',', '.'));
    final bedrooms = int.tryParse(_bedrooms.text.trim());
    return titleValid &&
        propertyTypeValid &&
        neighborhoodValid &&
        rent != null &&
        rent > 0 &&
        bedrooms != null &&
        bedrooms >= 0 &&
        _description.text.trim().length >= _formState.minimumDescriptionLength;
  }

  int _firstInvalidStep() {
    if (_title.text.trim().length < _formState.minimumTitleLength ||
        _propertyType == null ||
        _description.text.trim().length < _formState.minimumDescriptionLength) {
      return 0;
    }
    if (_neighborhood.text.trim().length < 2) return 1;
    final bedrooms = int.tryParse(_bedrooms.text.trim());
    if (bedrooms == null || bedrooms < 0) return 2;
    final rent = double.tryParse(_rent.text.trim().replaceAll(',', '.'));
    if (rent == null || rent <= 0) return 3;
    return 4;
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        leading: IconButton(
          onPressed: busy ? null : _back,
          icon: Icon(Icons.arrow_back),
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
                            color: Theme.of(context).colorScheme.surface,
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
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                      height: 1.5,
                                    ),
                              ),
                              const SizedBox(height: 22),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                transitionBuilder: (child, animation) =>
                                    FadeTransition(
                                      opacity: animation,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: const Offset(.035, 0),
                                          end: Offset.zero,
                                        ).animate(animation),
                                        child: child,
                                      ),
                                    ),
                                child: KeyedSubtree(
                                  key: ValueKey(_step),
                                  child: _buildStepContent(provider),
                                ),
                              ),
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
                              style: TextStyle(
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
    2 => 'Décrivez ses caractéristiques',
    3 => 'Fixez le loyer et les conditions',
    4 => 'Ajoutez les photos du logement',
    _ => 'Vérifiez votre annonce',
  };

  String get _stepDescription => switch (_step) {
    0 =>
      'Un titre précis, un type choisi et une description honnête aident les locataires à comprendre le logement.',
    1 =>
      'Indiquez le quartier sans publier de numéro de porte ni d’adresse résidentielle privée.',
    2 =>
      'Précisez le nombre de chambres. Zéro est une valeur valide pour un studio sans chambre séparée.',
    3 =>
      'Saisissez le montant exact du loyer mensuel et choisissez USD ou CDF. Les conditions complémentaires seront activées lorsqu’elles seront prises en charge par le contrat métier et l’API.',
    4 =>
      'Ajoutez jusqu’à 8 photos nettes et récentes. La première photo sera la couverture de votre annonce.',
    _ =>
      'Vérifiez l’aperçu public et corrigez chaque section avant de publier.',
  };

  Widget _buildStepHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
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
                child: Icon(
                  _stepIcons[_step],
                  color: AppColors.accentPressed,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _steps[_step],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                'Étape ${_step + 1}/${_steps.length}',
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: (_step + 1) / _steps.length),
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: AppColors.accentSoft,
                color: AppColors.accent,
              ),
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: List.generate(_steps.length, (index) {
              final complete = index < _step;
              final active = index == _step;
              return Expanded(
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 25,
                      height: 25,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active || complete
                            ? AppColors.accent
                            : AppColors.surfaceMuted,
                        border: Border.all(
                          color: active || complete
                              ? AppColors.accent
                              : AppColors.borderColorDark,
                        ),
                      ),
                      child: Center(
                        child: complete
                            ? const Icon(
                                Icons.check,
                                size: 15,
                                color: AppColors.black,
                              )
                            : Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: active
                                      ? AppColors.black
                                      : AppColors.textMuted,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _stepLabels[index],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? AppColors.black : AppColors.textMuted,
                      ),
                    ),
                  ],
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
    2 => _buildCharacteristicsFields(provider),
    3 => _buildRentFields(provider),
    4 => _buildPhotoFields(),
    _ => _buildSummary(),
  };

  Widget _buildInformationFields(ListingProvider provider) => Column(
    children: [
      _textField(
        _title,
        'Titre de l’annonce',
        hint: 'Ex. : Maison lumineuse de 2 chambres à Himbi',
        errorText: provider.fieldErrors['title'],
        validator: (value) => value == null || value.trim().length < _formState.minimumTitleLength
            ? 'Minimum ${_formState.minimumTitleLength} caractères'
            : null,
      ),
      const SizedBox(height: 14),
      DropdownButtonFormField<String>(
        initialValue: _propertyType,
        decoration: _formDecoration(
          'Type de logement',
          errorText: provider.fieldErrors['property_type'],
          icon: Icons.home_work_outlined,
        ),
        items: Listing.propertyTypes
            .map(
              (type) => DropdownMenuItem(
                value: type,
                child: Text(Listing.propertyTypeName(type)),
              ),
            )
            .toList(),
        validator: (value) =>
            value == null ? 'Choisissez un type de logement' : null,
        onChanged: (value) => setState(() => _propertyType = value),
      ),
      const SizedBox(height: 14),
      _textField(
        _description,
        'Description du logement',
        hint: 'Décrivez les pièces, l’état et les atouts du logement…',
        maxLines: 6,
        errorText: provider.fieldErrors['description'],
        validator: (value) => value == null || value.trim().length < _formState.minimumDescriptionLength
            ? 'Minimum ${_formState.minimumDescriptionLength} caractères'
            : null,
      ),
    ],
  );

  Widget _buildLocationFields(ListingProvider provider) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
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
                'Seul le quartier est utilisé dans la fiche publique. N’ajoutez pas ici de numéro de porte ou d’information privée.',
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _buildCharacteristicsFields(ListingProvider provider) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _textField(
        _bedrooms,
        'Nombre de chambres',
        hint: 'Ex. : 3 (0 pour un studio sans chambre séparée)',
        keyboardType: TextInputType.number,
        errorText: provider.fieldErrors['bedrooms'],
        validator: (value) {
          final count = int.tryParse(value?.trim() ?? '');
          return count == null || count < 0
              ? 'Indiquez un nombre entier égal ou supérieur à zéro'
              : null;
        },
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          'Si vous ne connaissez pas encore le nombre de chambres, enregistrez le logement comme brouillon. La valeur manquante restera distincte de zéro.',
        ),
      ),
    ],
  );

  Widget _buildRentFields(ListingProvider provider) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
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
              decoration: _formDecoration('Devise'),
              items: _formState.currencyOptions
                  .map((currency) => DropdownMenuItem(
                        value: currency,
                        child: Text(
                          _formState.isLegacyCurrency(currency)
                              ? '$currency (historique)'
                              : currency,
                        ),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _currency = value);
              },
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          'La caution, l’avance, la négociabilité et les conditions particulières ne sont pas encore des champs persistés par l’API. Pour éviter de perdre vos informations, ces options ne sont pas proposées dans ce formulaire.',
        ),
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
                onPressed: totalPhotos >= _formState.maxPhotos
                    ? null
                    : _pickGalleryPhotos,
                icon: Icon(Icons.photo_library_outlined),
                label: Text('Ajouter des photos'),
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
              child: IconButton(
                tooltip: 'Prendre une photo',
                onPressed: totalPhotos >= _formState.maxPhotos
                    ? null
                    : _takePhoto,
                icon: Icon(
                  Icons.camera_alt_outlined,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                'Galerie du logement',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: totalPhotos > 0
                    ? Theme.of(context).colorScheme.primaryContainer
                    : Theme.of(context).colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$totalPhotos/${_formState.maxPhotos} photos',
                style: TextStyle(
                  color: totalPhotos > 0
                      ? AppColors.accentPressed
                      : Theme.of(context).colorScheme.onSurfaceVariant,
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
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 38,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
                SizedBox(height: 10),
                Text(
                  'Montrez votre logement sous son meilleur jour',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Ajoutez jusqu’à 8 photos. La première sera la couverture visible dans le catalogue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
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
    final rent = _rent.text.trim();
    final bedrooms = _bedrooms.text.trim();
    final isPublished = _savedListing?.isPublished == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildListingPreview(),
        const SizedBox(height: 20),
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Icon(
                Icons.fact_check_outlined,
                color: AppColors.accentPressed,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vérifiez votre annonce',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Vous pouvez modifier chaque rubrique avant de continuer.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Informations générales',
          icon: Icons.home_work_outlined,
          onEdit: () => setState(() => _step = 0),
          children: [
            _summaryLine('Titre', _title.text.trim()),
            _summaryLine('Type', Listing.propertyTypeName(_propertyType)),
            _summaryLine('Description', _description.text.trim(), maxLines: 3),
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Localisation',
          icon: Icons.location_on_outlined,
          onEdit: () => setState(() => _step = 1),
          children: [
            _summaryLine(
              'Quartier',
              _neighborhood.text.trim(),
              icon: Icons.place_outlined,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Caractéristiques',
          icon: Icons.bedroom_parent_outlined,
          onEdit: () => setState(() => _step = 2),
          children: [
            _summaryLine(
              'Chambres',
              bedrooms.isEmpty
                  ? 'À compléter'
                  : bedrooms == '0'
                  ? '0 — aucune chambre séparée'
                  : bedrooms,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _summaryCard(
          title: 'Loyer et conditions',
          icon: Icons.payments_outlined,
          onEdit: () => setState(() => _step = 3),
          children: [
            _summaryLine(
              'Loyer mensuel',
              rent.isEmpty ? 'À compléter' : '$rent $_currency / mois',
              icon: Icons.account_balance_wallet_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isPublished ? AppColors.surfaceMuted : AppColors.accentSoft,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: isPublished
                  ? AppColors.borderColor
                  : AppColors.accent.withValues(alpha: .25),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isPublished
                    ? Icons.info_outline_rounded
                    : Icons.visibility_outlined,
                color: AppColors.accentPressed,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isPublished
                      ? 'Cette annonce est déjà publiée. Vos modifications seront appliquées à sa fiche.'
                      : 'La publication rendra cette annonce visible aux locataires. Vous pourrez aussi l’enregistrer comme brouillon.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.black,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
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

  Widget _buildListingPreview() {
    final totalPhotos = _existingPhotos.length + _newPhotos.length;
    final rent = _rent.text.trim();
    final bedrooms = int.tryParse(_bedrooms.text.trim());
    final images = <Widget>[
      ..._existingPhotos.map(
        (photo) => Image.network(
          photo.url,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
        ),
      ),
      ..._newPhotos.map((photo) => Image.file(photo, fit: BoxFit.cover)),
    ];
    final isPublished = _savedListing?.isPublished == true;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.borderColor),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: .055),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'APERÇU DE L’ANNONCE',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .9,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Aperçu côté locataire',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isPublished
                        ? AppColors.surfaceMuted
                        : AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPublished
                            ? Icons.check_circle_outline
                            : Icons.edit_note_rounded,
                        size: 15,
                        color: AppColors.accentPressed,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isPublished ? 'Publiée' : 'Brouillon',
                        style: const TextStyle(
                          color: AppColors.black,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: SizedBox(
                width: double.infinity,
                height: 205,
                child: images.isEmpty
                    ? const _PhotoPlaceholder()
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          images.first,
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black.withValues(alpha: .28),
                                  Colors.transparent,
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: .5),
                                ],
                                stops: const [0, .22, .58, 1],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            top: 12,
                            child: _previewBadge(
                              icon: Icons.star_rounded,
                              label: 'Photo de couverture',
                              background: Colors.white.withValues(alpha: .94),
                            ),
                          ),
                          Positioned(
                            right: 12,
                            top: 12,
                            child: _previewBadge(
                              icon: Icons.photo_library_outlined,
                              label:
                                  '$totalPhotos photo${totalPhotos == 1 ? '' : 's'}',
                              background: Colors.black.withValues(alpha: .55),
                              foreground: Colors.white,
                            ),
                          ),
                          Positioned(
                            left: 14,
                            right: 14,
                            bottom: 13,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  color: Colors.white,
                                  size: 17,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    _neighborhood.text.trim().isEmpty
                                        ? 'Quartier à préciser'
                                        : _neighborhood.text.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black54,
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          if (images.length > 1) ...[
            const SizedBox(height: 9),
            SizedBox(
              height: 54,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: images.length,
                separatorBuilder: (_, _) => const SizedBox(width: 7),
                itemBuilder: (context, index) => ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: SizedBox(
                    width: 58,
                    height: 54,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        images[index],
                        if (index == 0)
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: ColoredBox(
                              color: AppColors.accent.withValues(alpha: .94),
                              child: const SizedBox(
                                width: double.infinity,
                                child: Text(
                                  'Couverture',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.black,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 15, 17, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Listing.propertyTypeName(_propertyType).toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .8,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _title.text.trim().isEmpty
                      ? 'Titre de votre annonce'
                      : _title.text.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.black,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        rent.isEmpty ? 'Loyer à définir' : '$rent $_currency',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.black,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '/ mois',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _previewFeature(
                      Icons.bedroom_parent_outlined,
                      bedrooms == null
                          ? 'Chambres à préciser'
                          : bedrooms == 0
                          ? 'Studio'
                          : '$bedrooms chambre${bedrooms == 1 ? '' : 's'}',
                    ),
                    _previewFeature(
                      Icons.home_work_outlined,
                      Listing.propertyTypeName(_propertyType),
                    ),
                  ],
                ),
                if (_description.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 13),
                  Text(
                    _description.text.trim(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _step = 4),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Modifier les photos'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.black,
                      side: const BorderSide(color: AppColors.borderColor),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewBadge({
    required IconData icon,
    required String label,
    required Color background,
    Color foreground = AppColors.black,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewFeature(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.accentPressed),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.black,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard({
    required String title,
    required IconData icon,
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
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: AppColors.accentPressed),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: const Text('Modifier'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.accentPressed,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _summaryLine(
    String label,
    String value, {
    IconData? icon,
    int? maxLines,
  }) => Padding(
    padding: const EdgeInsets.only(top: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: AppColors.accentPressed),
          const SizedBox(width: 7),
        ] else
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        Expanded(
          child: Text(
            value.isEmpty ? 'À compléter' : value,
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.black,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildFooter(ListingProvider provider, bool busy) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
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
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.black,
                        side: const BorderSide(color: AppColors.borderColor),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: Text(
                        _savedListing?.isPublished == true
                            ? 'Enregistrer les modifications'
                            : 'Enregistrer le brouillon',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: busy || _savedListing?.isPublished == true
                          ? null
                          : _publish,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: AppColors.black,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: _publishing
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.rocket_launch_outlined, size: 17),
                                SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'Publier l’annonce',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  if (_step > 0)
                    TextButton(
                      onPressed: busy ? null : _back,
                      child: Text('Retour'),
                    ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Enregistrer le brouillon',
                    onPressed: busy ? null : _saveDraft,
                    icon: Icon(Icons.save_outlined),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: busy ? null : _continue,
                    child: provider.saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text('Continuer'),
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
      decoration: _formDecoration(
        label,
        hint: hint,
        errorText: errorText,
        icon: _fieldIcon(label),
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }

  InputDecoration _formDecoration(
    String label, {
    String? hint,
    String? errorText,
    IconData? icon,
    bool alignLabelWithHint = false,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.borderColor),
    );
    return InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: errorText,
      filled: true,
      fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
      prefixIcon: icon == null ? null : Icon(icon, color: AppColors.textMuted),
      contentPadding: const EdgeInsets.fromLTRB(14, 17, 14, 17),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: AppColors.accent, width: 1.6),
      ),
      alignLabelWithHint: alignLabelWithHint,
    );
  }

  IconData? _fieldIcon(String label) => switch (label) {
    'Titre de l’annonce' => Icons.title,
    'Description du logement' => Icons.notes_outlined,
    'Quartier' => Icons.location_on_outlined,
    'Nombre de chambres' => Icons.bedroom_parent_outlined,
    'Loyer mensuel' => Icons.payments_outlined,
    _ => null,
  };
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
              style: TextStyle(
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
            icon: Icon(Icons.close, size: 18),
          ),
        ),
        if (onMakeCover != null)
          Positioned(
            left: 4,
            bottom: 4,
            child: IconButton.filledTonal(
              tooltip: 'Définir comme couverture',
              onPressed: onMakeCover,
              icon: Icon(Icons.star_outline, size: 18),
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
