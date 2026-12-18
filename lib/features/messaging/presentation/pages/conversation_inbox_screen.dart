import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../routes/app_routes.dart';
import '../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../domain/entities/conversation.dart';
import '../providers/messaging_provider.dart';

class ConversationInboxScreen extends StatefulWidget {
  const ConversationInboxScreen({super.key});

  @override
  State<ConversationInboxScreen> createState() =>
      _ConversationInboxScreenState();
}

class _ConversationInboxScreenState extends State<ConversationInboxScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MessagingProvider>().loadInbox();
    });
    _scrollController.addListener(_loadMore);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_loadMore)
      ..dispose();
    super.dispose();
  }

  void _loadMore() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 260) {
      context.read<MessagingProvider>().loadInbox(refresh: false);
    }
  }

  void _search(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        context.read<MessagingProvider>().loadInbox(
          search: value,
          refresh: true,
        );
      }
    });
  }

  Future<void> _open(Conversation conversation) async {
    if (!mounted) return;
    await Navigator.of(context).pushNamed(
      AppRoutes.conversationChat,
      arguments: {'conversation_uuid': conversation.uuid},
    );
    if (mounted) context.read<MessagingProvider>().loadInbox();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final showGlobalNavigation = auth.isOwner || auth.isTenant;
    return Scaffold(
      drawer: showGlobalNavigation ? const LogeFacileDrawer() : null,
      bottomNavigationBar: showGlobalNavigation
          ? const LogeFacileBottomNavigation()
          : null,
      appBar: AppBar(
        leading: showGlobalNavigation
            ? Builder(
                builder: (drawerContext) => IconButton(
                  tooltip: 'Ouvrir le menu',
                  onPressed: () => Scaffold.of(drawerContext).openDrawer(),
                  icon: const Icon(Icons.menu_rounded),
                ),
              )
            : null,
        title: const Text('Messages'),
        actions: [
          Consumer<MessagingProvider>(
            builder: (context, provider, _) {
              final unread = provider.totalUnreadCount;
              if (unread == 0) return const SizedBox(width: 12);
              return Center(
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$unread non lu${unread > 1 ? 's' : ''}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Rechercher une conversation',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          _search('');
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Consumer<MessagingProvider>(
                builder: (context, provider, _) => Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('Non lus'),
                      selected: provider.unreadOnly,
                      onSelected: (selected) => provider.loadInbox(
                        unreadOnly: selected,
                        refresh: true,
                      ),
                    ),
                    FilterChip(
                      label: const Text('Archivés'),
                      selected: provider.archived,
                      onSelected: (selected) =>
                          provider.loadInbox(archived: selected, refresh: true),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Consumer<MessagingProvider>(
              builder: (context, provider, _) {
                if (provider.isLoadingInbox && provider.conversations.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.conversations.isEmpty) {
                  if (provider.error != null) {
                    return _InboxError(
                      message: provider.error!,
                      onRetry: () => provider.loadInbox(),
                    );
                  }
                  return const _InboxEmpty();
                }
                return RefreshIndicator(
                  onRefresh: () => provider.loadInbox(),
                  child: ListView.separated(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
                    itemCount:
                        provider.conversations.length +
                        (provider.isLoadingMoreInbox ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index >= provider.conversations.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final conversation = provider.conversations[index];
                      return _ConversationTile(
                        conversation: conversation,
                        onTap: () => _open(conversation),
                        onArchive: () async {
                          final ok = await provider.setArchived(
                            conversation,
                            !conversation.isArchived,
                          );
                          if (ok && mounted) {
                            await provider.loadInbox();
                          }
                        },
                        onMute: () => provider.setMuted(
                          conversation,
                          !conversation.isMuted,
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

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.onTap,
    required this.onArchive,
    required this.onMute,
  });

  final Conversation conversation;
  final VoidCallback onTap;
  final VoidCallback onArchive;
  final VoidCallback onMute;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lastMessage = conversation.lastMessage;
    final contextLabel =
        conversation.context?.title ??
        (conversation.context?.visitReference == null
            ? null
            : 'Visite ${conversation.context!.visitReference}');

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: theme.colorScheme.primaryContainer,
                backgroundImage: conversation.participant.avatar == null
                    ? null
                    : NetworkImage(conversation.participant.avatar!),
                child: conversation.participant.avatar == null
                    ? Text(
                        _initials(conversation.participant.name),
                        style: TextStyle(
                          color: theme.colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            conversation.participant.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: conversation.unreadCount > 0
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          _formatTime(
                            lastMessage?.createdAt ??
                                conversation.lastMessageAt,
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    if (contextLabel != null) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            conversation.context?.visitId == null
                                ? Icons.home_work_outlined
                                : Icons.event_outlined,
                            size: 13,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              contextLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 5),
                    Text(
                      lastMessage?.body ?? 'Commencez la conversation',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: conversation.unreadCount > 0
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                        fontWeight: conversation.unreadCount > 0
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              if (conversation.unreadCount > 0)
                Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    conversation.unreadCount > 99
                        ? '99+'
                        : '${conversation.unreadCount}',
                    style: TextStyle(
                      color: theme.colorScheme.onPrimary,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              PopupMenuButton<String>(
                tooltip: 'Options',
                onSelected: (value) {
                  if (value == 'archive') onArchive();
                  if (value == 'mute') onMute();
                },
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
        ),
      ),
    );
  }
}

class _InboxEmpty extends StatelessWidget {
  const _InboxEmpty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.forum_outlined,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              'Aucune conversation',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Vos échanges avec les propriétaires et locataires apparaîtront ici.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InboxError extends StatelessWidget {
  const _InboxError({required this.message, required this.onRetry});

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

String _initials(String value) {
  final parts = value.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  return parts.length > 1
      ? '${parts.first[0]}${parts[1][0]}'.toUpperCase()
      : parts.first[0].toUpperCase();
}

String _formatTime(DateTime? date) {
  if (date == null) return '';
  final local = date.toLocal();
  final now = DateTime.now();
  if (local.year == now.year &&
      local.month == now.month &&
      local.day == now.day) {
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
}
