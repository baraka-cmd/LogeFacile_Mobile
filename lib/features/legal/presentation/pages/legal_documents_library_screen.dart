import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/presentation/providers/auth_provider.dart';

import '../../domain/entities/legal_document.dart';
import '../providers/legal_provider.dart';
import '../widgets/legal_document_content.dart';

class LegalDocumentsLibraryScreen extends StatefulWidget {
  const LegalDocumentsLibraryScreen({super.key});

  @override
  State<LegalDocumentsLibraryScreen> createState() =>
      _LegalDocumentsLibraryScreenState();
}

class _LegalDocumentsLibraryScreenState
    extends State<LegalDocumentsLibraryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LegalProvider>().loadAllDocuments();
    });
  }

  Future<void> _reload() =>
      context.read<LegalProvider>().loadAllDocuments();

  IconData _iconFor(LegalDocument document) => switch (document.type) {
    LegalDocument.typeListingRules => Icons.home_work_outlined,
    LegalDocument.typeVisitRules => Icons.event_available_outlined,
    LegalDocument.typeReviewRules => Icons.rate_review_outlined,
    LegalDocument.typeModerationPolicy => Icons.shield_outlined,
    LegalDocument.typeOwnerVerificationPolicy => Icons.verified_user_outlined,
    LegalDocument.typePrivacyPolicy => Icons.privacy_tip_outlined,
    _ => Icons.description_outlined,
  };

  Future<void> _acceptDocument(
    BuildContext context,
    LegalProvider provider,
    LegalDocument document,
  ) async {
    final accepted = await provider.acceptDocument(
      document.id,
      context: 'legal_documents_library',
    );
    if (!mounted) return;
    if (accepted) {
      await provider.loadAllDocuments();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Votre acceptation a été enregistrée.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage ?? 'Acceptation impossible.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Documents et politiques')),
      body: Consumer<LegalProvider>(
        builder: (context, provider, _) {
          final documents = provider.documents
              .where((document) => document.isPublished)
              .toList(growable: false);

          if (provider.isLoading && documents.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.hasError && documents.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 42),
                    const SizedBox(height: 12),
                    const Text(
                      'Les documents légaux ne peuvent pas être chargés.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _reload,
            child: documents.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 120),
                      Icon(Icons.description_outlined, size: 44),
                      SizedBox(height: 12),
                      Center(child: Text('Aucun document publié pour le moment.')),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: documents.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final document = documents[index];
                      return Card(
                        clipBehavior: Clip.antiAlias,
                        child: ExpansionTile(
                          leading: Icon(
                            _iconFor(document),
                            color: theme.colorScheme.primary,
                          ),
                          title: Text(
                            document.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${document.typeLabel} • Version ${document.version} • Applicable le ${document.formattedEffectiveAt}',
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  LegalDocumentContent(content: document.content),
                                  if (document.requiresAcceptance &&
                                      context.watch<AuthProvider>().isAuthenticated) ...[
                                    const SizedBox(height: 16),
                                    if (document.isAccepted)
                                      const Text(
                                        'Vous avez accepté cette version.',
                                        style: TextStyle(fontWeight: FontWeight.w600),
                                      )
                                    else
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: FilledButton.icon(
                                          onPressed: provider.isLoading
                                              ? null
                                              : () => _acceptDocument(
                                                  context,
                                                  provider,
                                                  document,
                                                ),
                                          icon: const Icon(Icons.check_circle_outline),
                                          label: const Text('J’accepte cette version'),
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
