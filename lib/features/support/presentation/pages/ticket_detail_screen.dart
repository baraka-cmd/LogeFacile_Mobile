import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/support_provider.dart';

class TicketDetailScreen extends StatefulWidget {
  const TicketDetailScreen({super.key, required this.ticketId});

  final int ticketId;

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  final TextEditingController _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SupportProvider>().loadTicket(widget.ticketId);
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    final provider = context.read<SupportProvider>();
    final sent = await provider.sendTicketMessage(
      ticketId: widget.ticketId,
      message: message,
    );
    if (!mounted) return;

    if (sent != null) {
      _messageController.clear();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Impossible d’envoyer le message.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Détail de la demande')),
      body: Consumer<SupportProvider>(
        builder: (context, provider, _) {
          if (!context.watch<AuthProvider>().isAuthenticated) {
            return Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pushNamed('/login'),
                child: const Text('Se connecter'),
              ),
            );
          }
          final ticket = provider.activeTicket;
          if (provider.isLoading && ticket == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.hasError && ticket == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(provider.errorMessage ?? 'Demande introuvable.'),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => provider.loadTicket(widget.ticketId),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (ticket == null || ticket.id != widget.ticketId) {
            return const Center(child: Text('Demande introuvable.'));
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                ticket.ticketNumber,
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                            Chip(label: Text(ticket.statusLabel)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(ticket.subject, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text(ticket.description, style: theme.textTheme.bodyMedium),
                        const SizedBox(height: 8),
                        Text(
                          ticket.categoryLabel + ' • ' + ticket.priorityLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: provider.ticketMessages.isEmpty
                    ? Center(
                        child: Text(
                          'Aucun message supplémentaire pour le moment.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: provider.ticketMessages.length,
                        itemBuilder: (context, index) {
                          final message = provider.ticketMessages[index];
                          final ownMessage = message.isFromUser;
                          return Align(
                            alignment: ownMessage
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 320),
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: ownMessage
                                    ? colors.primaryContainer
                                    : colors.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    message.senderLabel,
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(message.message),
                                  if (message.hasAttachment) ...[
                                    const SizedBox(height: 8),
                                    const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.attach_file, size: 16),
                                        SizedBox(width: 4),
                                        Text('Pièce jointe'),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    message.formattedDate,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (ticket.isClosed)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: colors.surfaceContainerHighest,
                  child: const Text(
                    'Cette demande est fermée. Vous ne pouvez plus envoyer de message.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            minLines: 1,
                            maxLines: 4,
                            decoration: const InputDecoration(
                              hintText: 'Écrire un message à l’assistance…',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: provider.isSending ? null : _sendMessage,
                          icon: provider.isSending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.send),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
