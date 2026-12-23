import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_state_widgets.dart';
import '../../../../../routes/app_routes.dart';
import '../providers/public_owner_provider.dart';
import '../widgets/public_owner_card.dart';

class OwnersScreen extends StatefulWidget {
  const OwnersScreen({super.key});

  @override
  State<OwnersScreen> createState() => _OwnersScreenState();
}

class _OwnersScreenState extends State<OwnersScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PublicOwnerProvider>().loadOwners(refresh: true);
      }
    });
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        context.read<PublicOwnerProvider>().loadOwners(
          query: value,
          refresh: true,
        );
      }
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.extentAfter < 350) {
      context.read<PublicOwnerProvider>().loadOwners(
        query: _searchController.text,
      );
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Propriétaires',
          style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
        ),
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Rechercher un propriétaire ou une ville',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Effacer la recherche',
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                  icon: const Icon(Icons.close),
                ),
                filled: true,
                fillColor: AppColors.surfaceAlt,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: Consumer<PublicOwnerProvider>(
              builder: (context, provider, _) {
                if (provider.loading && provider.owners.isEmpty) {
                  return const AppLoadingState(
                    message: 'Chargement des propriétaires…',
                  );
                }
                if (provider.error != null && provider.owners.isEmpty) {
                  return AppErrorState(
                    message: provider.error!,
                    onRetry: () => provider.loadOwners(
                      query: _searchController.text,
                      refresh: true,
                    ),
                  );
                }
                if (provider.owners.isEmpty) {
                  return const AppEmptyState(
                    title: 'Aucun propriétaire trouvé',
                    message:
                        'Les propriétaires ayant des logements disponibles apparaîtront ici.',
                  );
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => provider.loadOwners(
                    query: _searchController.text,
                    refresh: true,
                  ),
                  child: GridView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.82,
                        ),
                    itemCount:
                        provider.owners.length + (provider.loadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= provider.owners.length) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        );
                      }
                      final owner = provider.owners[index];
                      return PublicOwnerCard(
                        owner: owner,
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.ownerDetail,
                          arguments: {'ownerId': owner.id},
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
