import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../routes/app_routes.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/conversation.dart';
import '../providers/messaging_provider.dart';

class ConversationChatScreen extends StatefulWidget {
  const ConversationChatScreen({super.key, required this.conversationUuid});

  final String conversationUuid;

  @override
  State<ConversationChatScreen> createState() => _ConversationChatScreenState();
}

class _ConversationChatScreenState extends State<ConversationChatScreen> {
  final _messageController = TextEditingController();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _refreshTimer;
  Timer? _searchDebounce;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final provider = context.read<MessagingProvider>();
      final opened = await provider.openConversation(widget.conversationUuid);
      if (opened && mounted) {
        _refreshTimer = Timer.periodic(
          const Duration(seconds: 20),
          (_) => provider.refreshMessages(),
        );
      }
    });
    _scrollController.addListener(_loadOlder);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchDebounce?.cancel();
    _messageController.dispose();
    _searchController.dispose();
    _scrollController
      ..removeListener(_loadOlder)
      ..dispose();
    super.dispose();
  }

  void _loadOlder() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels <= 120 &&
        !_loadingOlder) {
      _loadOlderPreservingPosition();
    }
  }

  bool _loadingOlder = false;

  Future<void> _loadOlderPreservingPosition() async {
    if (!_scrollController.hasClients) return;
    _loadingOlder = true;
    final oldPosition = _scrollController.position;
    final oldPixels = oldPosition.pixels;
    final oldMax = oldPosition.maxScrollExtent;
    await context.read<MessagingProvider>().loadOlderMessages();
    if (mounted && _scrollController.hasClients) {
      final newMax = _scrollController.position.maxScrollExtent;
      _scrollController.jumpTo(oldPixels + newMax - oldMax);
    }
    _loadingOlder = false;
  }

  void _searchMessages(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) context.read<MessagingProvider>().searchMessages(query);
    });
  }

  Future<void> _send({Message? retry}) async {
    final provider = context.read<MessagingProvider>();
    final body = retry?.body ?? _messageController.text;
    if (body.trim().isEmpty) return;
    final sent = await provider.sendMessage(body, retry: retry);
    if (sent && retry == null) {
      _messageController.clear();
      if (_scrollController.hasClients) {
        await _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    }
  }

  Future<void> _openWhatsApp(String? phone) async {
    if (phone == null || phone.trim().isEmpty) return;
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return;
    final uri = Uri.https('wa.me', '/$digits');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir WhatsApp.')),
      );
    }
  }

  void _openEmail(Conversation conversation) {
    Navigator.of(context).pushNamed(
      AppRoutes.conversationEmail,
      arguments: {
        'conversation_uuid': conversation.uuid,
        'recipient_name': conversation.participant.name,
        'recipient_email': conversation.participant.email,
      },
    );
  }

  Future<void> _conversationMenu(
    String action,
    Conversation conversation,
  ) async {
    final provider = context.read<MessagingProvider>();
    if (action == 'archive') {
      final ok = await provider.setArchived(
        conversation,
        !conversation.isArchived,
      );
      if (ok && mounted) Navigator.of(context).pop();
    } else if (action == 'mute') {
      await provider.setMuted(conversation, !conversation.isMuted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = context.watch<AuthProvider>().user?.id;
    return Consumer<MessagingProvider>(
      builder: (context, provider, _) {
        final conversation = provider.activeConversation;
        if (provider.isLoadingMessages && conversation == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (conversation == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Conversation')),
            body: _ChatError(
              message: provider.error ?? 'Conversation introuvable.',
              onRetry: () => provider.openConversation(widget.conversationUuid),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: _searching
                ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: _searchMessages,
                    decoration: const InputDecoration(
                      hintText: 'Rechercher dans la conversation',
                      border: InputBorder.none,
                    ),
                  )
                : Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundImage: conversation.participant.avatar == null
                            ? null
                            : NetworkImage(conversation.participant.avatar!),
                        child: conversation.participant.avatar == null
                            ? Text(_initials(conversation.participant.name))
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              conversation.participant.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 15),
                            ),
                            Text(
                              conversation.participant.role == 'owner'
                                  ? 'Propriétaire'
                                  : 'Locataire',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
            actions: [
              IconButton(
                tooltip: _searching
                    ? 'Fermer la recherche'
                    : 'Rechercher un message',
                onPressed: () {
                  setState(() {
                    _searching = !_searching;
                    if (!_searching) {
                      _searchController.clear();
                      provider.searchMessages('');
                    }
                  });
                },
                icon: Icon(_searching ? Icons.close : Icons.search_rounded),
              ),
              PopupMenuButton<String>(
                onSelected: (value) => _conversationMenu(value, conversation),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(
                      conversation.isArchived ? 'Désarchiver' : 'Archiver',
                    ),
                  ),
                  PopupMenuItem(
                    value: 'mute',
                    child: Text(
                      conversation.isMuted
                          ? 'Réactiver les notifications'
                          : 'Mettre en sourdine',
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              _ConversationContextBanner(conversation: conversation),
              if (provider.error != null)
                MaterialBanner(
                  content: Text(provider.error!),
                  actions: [
                    TextButton(
                      onPressed: provider.clearError,
                      child: const Text('Fermer'),
                    ),
                  ],
                ),
              Expanded(
                child: provider.isLoadingMessages
                    ? const Center(child: CircularProgressIndicator())
                    : provider.messages.isEmpty
                    ? const _EmptyChat()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                        itemCount:
                            provider.messages.length +
                            (provider.isLoadingOlderMessages ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (provider.isLoadingOlderMessages && index == 0) {
                            return const Padding(
                              padding: EdgeInsets.all(12),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final messageIndex =
                              index - (provider.isLoadingOlderMessages ? 1 : 0);
                          final message = provider.messages[messageIndex];
                          return _MessageBubble(
                            message: message,
                            mine: message.senderId == currentUserId,
                            onRetry:
                                message.localState == MessageLocalState.failed
                                ? () => _send(retry: message)
                                : null,
                          );
                        },
                      ),
              ),
              if (!_searching)
                SafeArea(
                  top: false,
                  child: _MessageComposer(
                    controller: _messageController,
                    sending: provider.isSending,
                    onSend: _send,
                    phone: conversation.participant.phone,
                    email: conversation.participant.email,
                    onWhatsApp: () =>
                        _openWhatsApp(conversation.participant.phone),
                    onEmail: () => _openEmail(conversation),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.sending,
    required this.onSend,
    required this.phone,
    required this.email,
    required this.onWhatsApp,
    required this.onEmail,
  });

  final TextEditingController controller;
  final bool sending;
  final Future<void> Function() onSend;
  final String? phone;
  final String? email;
  final VoidCallback onWhatsApp;
  final VoidCallback onEmail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (phone != null)
            IconButton(
              tooltip: 'Contacter sur WhatsApp',
              onPressed: onWhatsApp,
              icon: const Icon(Icons.chat_bubble_outline_rounded),
            ),
          if (email != null)
            IconButton(
              tooltip: 'Envoyer un e-mail',
              onPressed: onEmail,
              icon: const Icon(Icons.mail_outline_rounded),
            ),
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 5,
              maxLength: 5000,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'Écrire un message…',
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: (_) => onSend(),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: 'Envoyer',
            onPressed: sending ? null : onSend,
            icon: sending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.mine,
    this.onRetry,
  });

  final Message message;
  final bool mine;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = mine
        ? theme.colorScheme.primary
        : theme.colorScheme.surfaceContainerHigh;
    final foreground = mine
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .78,
        ),
        child: Card(
          color: color,
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(mine ? 18 : 4),
              bottomRight: Radius.circular(mine ? 4 : 18),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 9, 13, 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(message.body, style: TextStyle(color: foreground)),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (message.localState == MessageLocalState.failed) ...[
                      Text(
                        'Échec',
                        style: TextStyle(
                          color: theme.colorScheme.error,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (onRetry != null)
                        TextButton(
                          onPressed: onRetry,
                          style: TextButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.only(left: 5),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Réessayer'),
                        ),
                    ] else ...[
                      Text(
                        _time(message.createdAt),
                        style: TextStyle(
                          color: foreground.withValues(alpha: .72),
                          fontSize: 10,
                        ),
                      ),
                      if (mine) ...[
                        const SizedBox(width: 4),
                        Icon(
                          message.localState == MessageLocalState.sending
                              ? Icons.schedule_rounded
                              : message.isRead
                              ? Icons.done_all_rounded
                              : Icons.done_rounded,
                          size: 14,
                          color: foreground.withValues(alpha: .78),
                        ),
                      ],
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConversationContextBanner extends StatelessWidget {
  const _ConversationContextBanner({required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context) {
    final detail = conversation.context;
    if (detail == null) return const SizedBox.shrink();
    final title =
        detail.title ??
        (detail.visitReference == null
            ? 'Logement concerné'
            : 'Visite ${detail.visitReference}');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: Theme.of(
        context,
      ).colorScheme.primaryContainer.withValues(alpha: .45),
      child: Row(
        children: [
          Icon(
            detail.visitId == null
                ? Icons.home_work_outlined
                : Icons.event_outlined,
            size: 18,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          if (detail.listingId != null)
            TextButton(
              onPressed: () => Navigator.of(context).pushNamed(
                AppRoutes.listingDetail,
                arguments: {'listingId': detail.listingId},
              ),
              child: const Text('Voir'),
            ),
        ],
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        'Démarrez votre échange en envoyant un premier message.',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ),
  );
}

class _ChatError extends StatelessWidget {
  const _ChatError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: onRetry,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    ),
  );
}

class ContactEmailScreen extends StatefulWidget {
  const ContactEmailScreen({
    super.key,
    required this.conversationUuid,
    required this.recipientName,
    required this.recipientEmail,
  });

  final String conversationUuid;
  final String recipientName;
  final String recipientEmail;

  @override
  State<ContactEmailScreen> createState() => _ContactEmailScreenState();
}

class _ContactEmailScreenState extends State<ContactEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _body = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate() || _sending) return;
    setState(() => _sending = true);
    try {
      await context.read<MessagingProvider>().sendContactEmail(
        subject: _subject.text.trim(),
        body: _body.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Votre e-mail a été envoyé.')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Contacter par e-mail')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                child: Icon(Icons.alternate_email_rounded),
              ),
              title: Text(widget.recipientName),
              subtitle: Text(widget.recipientEmail),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _subject,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Objet',
                prefixIcon: Icon(Icons.subject_rounded),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.length < 3) {
                  return 'L’objet doit contenir 3 caractères minimum.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _body,
              minLines: 7,
              maxLines: 12,
              maxLength: 5000,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Votre message',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.length < 10) {
                  return 'Le message doit contenir 10 caractères minimum.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(_sending ? 'Envoi en cours…' : 'Envoyer l’e-mail'),
            ),
          ],
        ),
      ),
    );
  }
}

String _initials(String value) {
  final parts = value.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  return parts.length > 1
      ? '${parts.first[0]}${parts[1][0]}'.toUpperCase()
      : parts.first[0].toUpperCase();
}

String _time(DateTime? date) {
  if (date == null) return '';
  final local = date.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}
