import 'package:flutter/material.dart';

import '../../../listings/presentation/pages/listing_search_screen.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  Widget build(BuildContext context) =>
      ListingSearchScreen(initialQuery: initialQuery);
}
