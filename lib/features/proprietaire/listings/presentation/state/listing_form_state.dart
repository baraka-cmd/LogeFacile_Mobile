import 'dart:io';

import 'package:flutter/widgets.dart';

import '../../../../shared/listings/domain/entities/listing.dart';

/// Shared, UI-independent state for the owner listing form.
///
/// The screen owns navigation and presentation; this object owns the values
/// that must survive step changes and be serialized into the existing API.
class ListingFormState {
  static const maxPhotos = 8;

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
