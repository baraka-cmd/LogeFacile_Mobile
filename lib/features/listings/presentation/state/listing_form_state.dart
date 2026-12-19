import 'dart:io';

import 'package:flutter/widgets.dart';

import '../../domain/entities/listing.dart';

/// Shared, UI-independent state for the owner listing form.
///
/// The screen owns navigation and presentation; this object owns the values
/// that must survive step changes and be serialized into the existing API.
class ListingFormState {
  int maxPhotos = 8;
  int maxImageSizeKb = 5120;
  int minimumTitleLength = 5;
  int minimumDescriptionLength = 10;
  bool requirePhotoForPublication = true;
  List<String> allowedCurrencies = ['USD', 'CDF'];

  List<String> get currencyOptions => List.unmodifiable([
    ...allowedCurrencies,
    if (currency.isNotEmpty && !allowedCurrencies.contains(currency)) currency,
  ]);

  bool isLegacyCurrency(String value) => !allowedCurrencies.contains(value);

  void applyConfiguration({
    required int maxListingImages,
    required int maxImageSizeKb,
    required int minimumTitleLength,
    required int minimumDescriptionLength,
    required bool requirePhotoForPublication,
    required List<String> allowedCurrencies,
    required String defaultCurrency,
    bool preserveCurrentCurrency = false,
  }) {
    maxPhotos = maxListingImages.clamp(1, 20).toInt();
    this.maxImageSizeKb = maxImageSizeKb.clamp(256, 10240).toInt();
    this.minimumTitleLength = minimumTitleLength.clamp(5, 100).toInt();
    this.minimumDescriptionLength = minimumDescriptionLength.clamp(10, 10000).toInt();
    this.requirePhotoForPublication = requirePhotoForPublication;

    final supported = allowedCurrencies
        .map((value) => value.trim().toUpperCase())
        .where((value) =>
            value.length == 3 &&
            value.codeUnits.every((code) => code >= 65 && code <= 90))
        .toSet()
        .toList()
      ..sort();
    this.allowedCurrencies = supported.isEmpty ? ['USD', 'CDF'] : supported;

    if (!preserveCurrentCurrency || currency.isEmpty) {
      currency = this.allowedCurrencies.contains(defaultCurrency)
          ? defaultCurrency
          : this.allowedCurrencies.first;
    }
  }

  final TextEditingController title = TextEditingController();
  final TextEditingController neighborhood = TextEditingController();
  final TextEditingController rent = TextEditingController();

  /// Empty means unknown; `0` remains a valid studio value.
  final TextEditingController bedrooms = TextEditingController();
  final TextEditingController description = TextEditingController();

  final List<File> newPhotos = <File>[];
  List<ListingPhoto> existingPhotos = <ListingPhoto>[];

  int addPhotos(Iterable<File> photos) {
    final incoming = photos.toList(growable: false);
    final available = maxPhotos - existingPhotos.length - newPhotos.length;
    final acceptedCount = available.clamp(0, incoming.length).toInt();
    newPhotos.addAll(incoming.take(acceptedCount));
    return incoming.length - acceptedCount;
  }

  String? propertyType;
  String currency = 'USD';
  double? originalRent;
  String originalCurrency = 'USD';

  void fillFromListing(Listing listing) {
    title.text = listing.title;
    propertyType = listing.propertyType;
    neighborhood.text = listing.neighborhood;
    rent.text = listing.monthlyRent > 0 ? listing.monthlyRent.toString() : '';
    bedrooms.text = listing.bedrooms?.toString() ?? '';
    description.text = listing.description;
    currency = listing.currency;
    originalRent = listing.monthlyRent;
    originalCurrency = listing.currency;
    existingPhotos = List<ListingPhoto>.of(listing.photos);
  }

  Map<String, dynamic> toPayload() {
    final parsedRent = double.tryParse(rent.text.trim().replaceAll(',', '.'));
    final parsedBedrooms = int.tryParse(bedrooms.text.trim());

    return {
      'title': title.text.trim().isEmpty ? null : title.text.trim(),
      'property_type': propertyType,
      'neighborhood': neighborhood.text.trim().isEmpty
          ? null
          : neighborhood.text.trim(),
      'monthly_rent': parsedRent != null && parsedRent > 0 ? parsedRent : null,
      'currency': currency,
      'bedrooms': parsedBedrooms != null && parsedBedrooms >= 0
          ? parsedBedrooms
          : null,
      'description': description.text.trim().isEmpty
          ? null
          : description.text.trim(),
    };
  }

  void dispose() {
    title.dispose();
    neighborhood.dispose();
    rent.dispose();
    bedrooms.dispose();
    description.dispose();
  }
}
).hasMatch(value))
        .toSet()
        .toList()
      ..sort();
    this.allowedCurrencies = supported.isEmpty ? ['USD', 'CDF'] : supported;
    if (!preserveCurrentCurrency || currency.isEmpty) {
      currency = this.allowedCurrencies.contains(defaultCurrency)
          ? defaultCurrency
          : this.allowedCurrencies.first;
    }
  }

  final TextEditingController title = TextEditingController();
  final TextEditingController neighborhood = TextEditingController();
  final TextEditingController rent = TextEditingController();

  /// Empty means unknown; `0` remains a valid studio value.
  final TextEditingController bedrooms = TextEditingController();
  final TextEditingController description = TextEditingController();

  final List<File> newPhotos = <File>[];
  List<ListingPhoto> existingPhotos = <ListingPhoto>[];

  int addPhotos(Iterable<File> photos) {
    final incoming = photos.toList(growable: false);
    final available = maxPhotos - existingPhotos.length - newPhotos.length;
    final acceptedCount = available.clamp(0, incoming.length).toInt();
    newPhotos.addAll(incoming.take(acceptedCount));
    return incoming.length - acceptedCount;
  }

  String? propertyType;
  String currency = 'USD';
  double? originalRent;
  String originalCurrency = 'USD';

  void fillFromListing(Listing listing) {
    title.text = listing.title;
    propertyType = listing.propertyType;
    neighborhood.text = listing.neighborhood;
    rent.text = listing.monthlyRent > 0 ? listing.monthlyRent.toString() : '';
    bedrooms.text = listing.bedrooms?.toString() ?? '';
    description.text = listing.description;
    currency = listing.currency;
    originalRent = listing.monthlyRent;
    originalCurrency = listing.currency;
    existingPhotos = List<ListingPhoto>.of(listing.photos);
  }

  Map<String, dynamic> toPayload() {
    final parsedRent = double.tryParse(rent.text.trim().replaceAll(',', '.'));
    final parsedBedrooms = int.tryParse(bedrooms.text.trim());

    return {
      'title': title.text.trim().isEmpty ? null : title.text.trim(),
      'property_type': propertyType,
      'neighborhood': neighborhood.text.trim().isEmpty
          ? null
          : neighborhood.text.trim(),
      'monthly_rent': parsedRent != null && parsedRent > 0 ? parsedRent : null,
      'currency': currency,
      'bedrooms': parsedBedrooms != null && parsedBedrooms >= 0
          ? parsedBedrooms
          : null,
      'description': description.text.trim().isEmpty
          ? null
          : description.text.trim(),
    };
  }

  void dispose() {
    title.dispose();
    neighborhood.dispose();
    rent.dispose();
    bedrooms.dispose();
    description.dispose();
  }
}
