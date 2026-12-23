import 'package:flutter/material.dart';

import '../../../../../shared/listings/data/listing_api.dart';
import '../../../../listings/presentation/pages/listing_search_screen.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key, this.initialQuery, this.api});

  final String? initialQuery;
  final ListingApi? api;

  @override
  Widget build(BuildContext context) =>
      ListingSearchScreen(initialQuery: initialQuery, api: api);
}
