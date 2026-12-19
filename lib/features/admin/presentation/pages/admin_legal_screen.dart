import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/sources/admin_governance_api.dart';
import '../widgets/admin_scaffold.dart';

class AdminLegalScreen extends StatefulWidget {
  const AdminLegalScreen({super.key});

  @override
  State<AdminLegalScreen> createState() => _AdminLegalScreenState();
}

class _AdminLegalScreenState extends State<AdminLegalScreen> {
  final _api = AdminGovernanceApi();
  List<Map<String, dynamic>> _documents = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final documents = await _api.getLegalDocuments();
      if (!mounted) return;
      setState(() {
        _documents = documents;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AdminScaffold(
    title: 'Documents légaux',
    subtitle: 'Brouillons, versions et publications',
    currentRoute: AppRoutes.adminLegal,
    onNavigate: (route) {
      if (route.isNotEmpty) Navigator.of(context).pushNamed(route);
    },
    onNotificationsTap: () {
      Navigator.of(context).pushNamed(AppRoutes.adminNotifications);
    },
    child: _body(),
  );

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            OutlinedButton(onPressed: _load, child: const Text('Réessayer')),
          ],
        ),
      );
    }
    final user = context.watch<AuthProvider>().user;
    final canManage =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.legal.manage') == true;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          if (canManage) ...[
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => _editDocument(),
                icon: const Icon(Icons.add),
                label: const Text('Nouveau document'),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (_documents.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('Aucun document enregistré.')),
            )
          else
            ..._documents.map(_documentCard),
        ],
      ),
    );
  }

  Widget _documentCard(Map<String, dynamic> document) {
    final id = (document['id'] as num?)?.toInt();
    final draft = document['draft'] is Map
        ? Map<String, dynamic>.from(document['draft'] as Map)
        : null;
    final draftStatus = draft?['status'] as String?;
    final status = draftStatus ?? document['status'] as String? ?? 'draft';
    final audienceLabel = _audienceLabel('${document['audience'] ?? 'all'}');
    final acceptanceLabel = (draft?['requires_acceptance'] ?? document['requires_acceptance']) == true
        ? ' · Acceptation requise'
        : '';
    final publicationDate = _dateLabel(draft?['published_at'] ?? document['published_at']);
    final effectiveDate = _dateLabel(draft?['effective_at'] ?? document['effective_at']);
    final user = context.watch<AuthProvider>().user;
    final canManage =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.legal.manage') == true;
    final canApprove =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.legal.approve') == true;
    final publishable = draftStatus == 'approved' || draftStatus == 'scheduled';
    final canPublish =
        user?.isAdmin == true ||
        user?.permissions.contains('admin.legal.publish') == true;
    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${document['title'] ?? 'Document'}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  _statusLabel(status),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${document['type'] ?? ''} · $audienceLabel$acceptanceLabel · version ${document['version'] ?? ''}'
              '${draft == null ? '' : ' · version de travail ${draft['version']} (${_statusLabel(draftStatus ?? 'draft')})'}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
            if (document['published_at'] != null ||
                document['effective_at'] != null ||
                draft?['effective_at'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  draftStatus == 'scheduled'
                      ? document['published_at'] != null
                          ? 'Version actuelle publiée le $publicationDate · Nouvelle version prévue pour le $effectiveDate'
                          : 'Publication programmée pour le $effectiveDate'
                      : 'Publication : $publicationDate · Entrée en vigueur : $effectiveDate',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            if ((draft?['review_note'] as String?)?.trim().isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Corrections demandées : ${draft!['review_note']}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            Wrap(
              children: [
                TextButton.icon(
                  onPressed: canManage && draft != null
                      ? () => _editDocument(document, draft)
                      : canManage
                      ? () => _editDocument(document)
                      : null,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(
                    publishable ? 'Modifier le brouillon' : 'Nouvelle version',
                  ),
                ),
                if (draftStatus == 'draft' && canManage && id != null)
                  TextButton.icon(
                    onPressed: () => _submitForReview(id),
                    icon: const Icon(Icons.rate_review_outlined, size: 18),
                    label: const Text('Soumettre à validation'),
                  ),
                if (draftStatus == 'in_review' && canApprove && id != null)
                  TextButton.icon(
                    onPressed: () => _requestChanges(id),
                    icon: const Icon(Icons.edit_note_outlined, size: 18),
                    label: const Text('Demander des corrections'),
                  ),
                if (draftStatus == 'in_review' && canApprove && id != null)
                  TextButton.icon(
                    onPressed: () => _approve(id),
                    icon: const Icon(Icons.verified_outlined, size: 18),
                    label: const Text('Approuver'),
                  ),
                if (publishable && id != null && canPublish)
                  TextButton.icon(
                    onPressed: () => _publish(id),
                    icon: const Icon(Icons.publish_outlined, size: 18),
                    label: const Text('Publier'),
                  ),
                if (publishable && id != null && canPublish)
                  TextButton.icon(
                    onPressed: () => _schedule(id),
                    icon: const Icon(Icons.schedule, size: 18),
                    label: const Text('Programmer'),
                  ),
                if ((document['is_active'] == true ||
                        draft?['status'] == 'scheduled') &&
                    id != null &&
                    canPublish)
                  TextButton.icon(
                    onPressed: () => _unpublish(id),
                    icon: const Icon(Icons.visibility_off_outlined, size: 18),
                    label: Text(
                      draft?['status'] == 'scheduled'
                          ? 'Annuler la programmation'
                          : 'Dépublier',
                    ),
                  ),
                if (id != null)
                  TextButton.icon(
                    onPressed: () => _showVersions(id),
                    icon: const Icon(Icons.history, size: 18),
                    label: const Text('Versions'),
                  ),
                if (document['is_active'] != true && id != null && canManage)
                  TextButton.icon(
                    onPressed: () => _archive(id),
                    icon: const Icon(Icons.archive_outlined, size: 18),
                    label: const Text('Archiver'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editDocument([
    Map<String, dynamic>? document,
    Map<String, dynamic>? draft,
  ]) async {
    final title = TextEditingController(
      text: '${draft?['title'] ?? document?['title'] ?? ''}',
    );
    final slug = TextEditingController(
      text: '${draft?['slug'] ?? document?['slug'] ?? ''}',
    );
    final content = TextEditingController(
      text: '${draft?['content'] ?? document?['content'] ?? ''}',
    );
    final version = TextEditingController(
      text: '${draft?['version'] ?? _nextVersion(document?['version'])}',
    );
    final formKey = GlobalKey<FormState>();
    var type = '${draft?['type'] ?? document?['type'] ?? 'terms_conditions'}';
    var audience = '${document?['audience'] ?? 'all'}';
    var requiresAcceptance =
        draft?['requires_acceptance'] as bool? ??
        document?['requires_acceptance'] as bool? ??
        false;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(document == null ? 'Nouveau document' : 'Version légale'),
          content: SizedBox(
            width: 520,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: title,
                      decoration: const InputDecoration(labelText: 'Titre'),
                      validator: _required,
                    ),
                    TextFormField(
                      controller: slug,
                      decoration: const InputDecoration(labelText: 'Slug API'),
                      validator: _required,
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: type,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: const [
                        DropdownMenuItem(
                          value: 'terms_conditions',
                          child: Text('Conditions d’utilisation'),
                        ),
                        DropdownMenuItem(
                          value: 'privacy_policy',
                          child: Text('Confidentialité'),
                        ),
                        DropdownMenuItem(
                          value: 'refund_policy',
                          child: Text('Remboursement'),
                        ),
                        DropdownMenuItem(
                          value: 'shipping_policy',
                          child: Text('Livraison'),
                        ),
                        DropdownMenuItem(
                          value: 'listing_rules',
                          child: Text('Règles de publication des annonces'),
                        ),
                        DropdownMenuItem(
                          value: 'visit_rules',
                          child: Text('Règles relatives aux visites'),
                        ),
                        DropdownMenuItem(
                          value: 'review_rules',
                          child: Text('Règles relatives aux avis'),
                        ),
                        DropdownMenuItem(
                          value: 'moderation_policy',
                          child: Text('Politique de modération'),
                        ),
                        DropdownMenuItem(
                          value: 'owner_verification_policy',
                          child: Text('Vérification des propriétaires'),
                        ),
                        DropdownMenuItem(
                          value: 'about',
                          child: Text('À propos'),
                        ),
                        DropdownMenuItem(value: 'other', child: Text('Autre')),
                      ],
                      onChanged: (value) {
                        if (value != null) setDialogState(() => type = value);
                      },
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: audience,
                      decoration: const InputDecoration(labelText: 'Audience du document'),
                      items: const [
                        DropdownMenuItem(value: 'all', child: Text('Tous les utilisateurs')),
                        DropdownMenuItem(value: 'tenant', child: Text('Locataires')),
                        DropdownMenuItem(value: 'owner', child: Text('Propriétaires')),
                      ],
                      onChanged: document?['is_active'] == true
                          ? null
                          : (value) {
                              if (value != null) setDialogState(() => audience = value);
                            },
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: requiresAcceptance,
                      title: const Text('Exiger une acceptation explicite'),
                      subtitle: const Text(
                        'L’acceptation est exigée pour les versions de ce document.',
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: document?['is_active'] == true
                          ? null
                          : (value) {
                              if (value != null) {
                                setDialogState(() => requiresAcceptance = value);
                              }
                            },
                    ),
                    TextFormField(
                      controller: version,
                      decoration: const InputDecoration(labelText: 'Version'),
                      validator: (value) {
                        if (!RegExp(
                          r'^\d+\.\d+(\.\d+)?$',
                        ).hasMatch(value ?? '')) {
                          return 'Utilisez un format du type 1.0 ou 1.0.1.';
                        }
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: content,
                      decoration: const InputDecoration(labelText: 'Contenu'),
                      minLines: 5,
                      maxLines: 10,
                      validator: _required,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Enregistrer brouillon'),
            ),
            TextButton.icon(
              onPressed: () => showDialog<void>(
                context: dialogContext,
                builder: (previewContext) => AlertDialog(
                  title: Text(title.text),
                  content: SizedBox(
                    width: 480,
                    child: SingleChildScrollView(
                      child: SelectableText(
                        content.text.replaceAll(
                          RegExp(r'<[^>]*>'),
                          '',
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(previewContext),
                      child: const Text('Fermer'),
                    ),
                  ],
                ),
              ),
              icon: const Icon(Icons.preview_outlined),
              label: const Text('Aperçu'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      try {
        await _api.saveLegalDocument(
          id: (document?['id'] as num?)?.toInt(),
          title: title.text.trim(),
          slug: slug.text.trim(),
          type: type,
          content: content.text.trim(),
          version: version.text.trim(),
          audience: audience,
          requiresAcceptance: requiresAcceptance,
        );
        await _load();
        _message('Brouillon enregistré.');
      } catch (error) {
        _message(error.toString());
      }
    }
    title.dispose();
    slug.dispose();
    content.dispose();
    version.dispose();
  }

  Future<void> _publish(int id) async {
    if (!await _confirm('Publier immédiatement cette version ?')) return;
    try {
      await _api.publishLegalDocument(id);
      await _load();
      _message('Document publié.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _submitForReview(int id) async {
    try {
      await _api.submitLegalDocumentForReview(id);
      await _load();
      _message('Version soumise à validation.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _requestChanges(int id) async {
    final reason = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Demander des corrections'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: reason,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            maxLength: 2000,
            decoration: const InputDecoration(
              labelText: 'Motif des corrections',
              hintText: 'Précisez les éléments à corriger...',
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              if ((value ?? '').trim().length < 5) {
                return 'Indiquez un motif d’au moins 5 caractères.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
    final message = reason.text.trim();
    reason.dispose();
    if (submitted != true || message.isEmpty) return;

    try {
      await _api.requestLegalDocumentChanges(id, reason: message);
      await _load();
      _message('Corrections demandées. La version est revenue en brouillon.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _approve(int id) async {
    if (!await _confirm('Approuver cette version légale ?')) return;
    try {
      await _api.approveLegalDocument(id);
      await _load();
      _message('Version approuvée. Elle peut maintenant être publiée.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _schedule(int id) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      firstDate: now.add(const Duration(days: 1)),
      lastDate: DateTime(now.year + 5),
      initialDate: now.add(const Duration(days: 1)),
    );
    if (date == null) return;
    try {
      await _api.publishLegalDocument(
        id,
        effectiveAt: DateTime(date.year, date.month, date.day),
      );
      await _load();
      _message('Publication programmée.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _unpublish(int id) async {
    if (!await _confirm(
      'Dépublier ce document et ses versions programmées ?',
    )) {
      return;
    }
    try {
      await _api.unpublishLegalDocument(id);
      await _load();
      _message('Document dépublié.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _archive(int id) async {
    if (!await _confirm('Archiver définitivement ce document ?')) return;
    try {
      await _api.archiveLegalDocument(id);
      await _load();
      _message('Document archivé.');
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _showVersions(int id) async {
    try {
      final versions = await _api.getLegalVersions(id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Historique des versions'),
          content: SizedBox(
            width: 460,
            child: versions.isEmpty
                ? const Text('Aucune version enregistrée.')
                : ListView(
                    shrinkWrap: true,
                    children: versions
                        .map(
                          (version) => ListTile(
                            title: Text(
                              'Version ${version['version']} · ${_statusLabel('${version['status']}')}',
                            ),
                            subtitle: Text(
                              [
                                if (version['created_at'] != null)
                                  'Créée le ${_dateLabel(version['created_at'])}',
                                if (version['changed_by'] != null)
                                  'Préparée par ${version['changed_by']}',
                                if (version['reviewed_by'] != null)
                                  'Révisée par ${version['reviewed_by']}'
                                  '${version['reviewed_at'] == null ? '' : ' le ${_dateLabel(version['reviewed_at'])}'}',
                                if (version['published_at'] != null)
                                  'Publiée le ${_dateLabel(version['published_at'])}',
                                if (version['effective_at'] != null)
                                  'Applicable dès le ${_dateLabel(version['effective_at'])}',
                                if ((version['review_note'] as String?)?.trim().isNotEmpty == true)
                                  'Corrections : ${version['review_note']}',
                              ].join(' · '),
                            ),
                          ),
                        )
                        .toList(),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<bool> _confirm(String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Retour'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmer'),
            ),
          ],
        ),
      ) ??
      false;

  String? _required(String? value) =>
      value?.trim().isNotEmpty == true ? null : 'Ce champ est obligatoire.';

  String _nextVersion(dynamic current) {
    if (current == null || '$current'.trim().isEmpty) return '1.0';
    final parts = '$current'.split('.');
    final major = int.tryParse(parts.first) ?? 1;
    return '$major.${(int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0) + 1}';
  }

  String _dateLabel(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '—';
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day/$month/${local.year}';
  }

  String _audienceLabel(String audience) => switch (audience) {
    'tenant' => 'Locataires',
    'owner' => 'Propriétaires',
    _ => 'Tous',
  };

  String _statusLabel(String status) => switch (status) {
    'published' => 'Publié',
    'scheduled' => 'Programmé',
    'in_review' => 'En révision',
    'approved' => 'Approuvé',
    _ => 'Brouillon',
  };

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}
