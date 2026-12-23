import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../shared/listings/domain/entities/listing.dart';

class OwnerDashboardHero extends StatefulWidget {
  const OwnerDashboardHero({
    required this.ownerName,
    required this.listings,
    required this.onAddListing,
    this.ownerAvatarUrl,
    super.key,
  });

  final String ownerName;
  final List<Listing> listings;
  final String? ownerAvatarUrl;
  final VoidCallback onAddListing;

  @override
  State<OwnerDashboardHero> createState() => _OwnerDashboardHeroState();
}

class _OwnerDashboardHeroState extends State<OwnerDashboardHero> {
  final PageController _pageController = PageController();
  Timer? _autoPlayTimer;
  int _currentPage = 0;

  List<Listing> get _listingsWithPhotos => widget.listings
      .where((listing) => listing.galleryUrls.isNotEmpty)
      .take(3)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _startAutoPlay();
  }

  @override
  void didUpdateWidget(covariant OwnerDashboardHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listings != widget.listings) {
      _autoPlayTimer?.cancel();
      _currentPage = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
      _startAutoPlay();
    }
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoPlay() {
    if (_listingsWithPhotos.length < 2) return;
    _autoPlayTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % _listingsWithPhotos.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final listings = _listingsWithPhotos;
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 204,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (listings.isEmpty)
              const DecoratedBox(
                decoration: BoxDecoration(gradient: AppColors.heroGradient),
                child: _HeroDecoration(),
              )
            else
              PageView.builder(
                controller: _pageController,
                itemCount: listings.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) => Image.network(
                  listings[index].galleryUrls.first,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const DecoratedBox(
                    decoration: BoxDecoration(gradient: AppColors.heroGradient),
                    child: _HeroDecoration(),
                  ),
                ),
              ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    Color(0x16000000),
                    Color(0xB8000000),
                    Color(0xE6000000),
                  ],
                  stops: [0, .48, 1],
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: _OwnerAvatar(url: widget.ownerAvatarUrl),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: const Text(
                      'ESPACE PROPRIÉTAIRE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bonjour ${widget.ownerName.isEmpty ? 'propriétaire' : widget.ownerName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Gérez vos logements et développez votre activité.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: .88),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        width: 220,
                        child: FilledButton.icon(
                          onPressed: widget.onAddListing,
                          style: FilledButton.styleFrom(
                            backgroundColor: colors.primary,
                            foregroundColor: colors.onPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            minimumSize: const Size(0, 40),
                          ),
                          icon: const Icon(Icons.add_home_outlined, size: 18),
                          label: const Text(
                            'Ajouter un logement',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (listings.length > 1)
                        Row(
                          children: List.generate(
                            listings.length,
                            (index) => AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.only(left: 5),
                              width: index == _currentPage ? 18 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: index == _currentPage
                                    ? Colors.white
                                    : Colors.white54,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerAvatar extends StatelessWidget {
  const _OwnerAvatar({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final imageUrl = url?.trim();
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .2),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white70, width: 1.5),
      ),
      child: ClipOval(
        child: imageUrl == null || imageUrl.isEmpty
            ? const Icon(Icons.person_outline, color: Colors.white, size: 24)
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.person_outline,
                  color: Colors.white,
                  size: 24,
                ),
              ),
      ),
    );
  }
}

class _HeroDecoration extends StatelessWidget {
  const _HeroDecoration();

  @override
  Widget build(BuildContext context) => const Align(
    alignment: Alignment.centerRight,
    child: Padding(
      padding: EdgeInsets.only(right: 20),
      child: Icon(Icons.apartment_rounded, size: 112, color: Colors.white12),
    ),
  );
}
