import 'package:flutter/material.dart';

class LegalDocumentContent extends StatelessWidget {
  const LegalDocumentContent({super.key, required this.content});

  final String content;

  String _plainText(String value) => value.replaceAll('**', '').trim();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final lines = content.split('\n');
    final headingNames = lines
        .where((line) => line.startsWith('## '))
        .map((line) => line.substring(3).trim())
        .where((name) => name.isNotEmpty && name.toLowerCase() != 'sommaire')
        .toList(growable: false);
    final headingKeys = <String, GlobalKey>{
      for (final heading in headingNames) heading: GlobalKey(),
    };

    final children = <Widget>[];
    if (headingNames.isNotEmpty) {
      children.add(
        Card(
          color: colors.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sommaire', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: headingNames.map((heading) {
                    return ActionChip(
                      label: Text(heading),
                      onPressed: () {
                        final target = headingKeys[heading]?.currentContext;
                        if (target != null) {
                          Scrollable.ensureVisible(
                            target,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        }
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      );
      children.add(const SizedBox(height: 18));
    }

    var skippingOriginalContents = false;
    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) {
        children.add(const SizedBox(height: 8));
      } else if (line.startsWith('# ')) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              _plainText(line.substring(2)),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      } else if (line.startsWith('## ')) {
        final heading = line.substring(3).trim();
        skippingOriginalContents = heading.toLowerCase() == 'sommaire';
        if (skippingOriginalContents) continue;
        children.add(
          Padding(
            key: headingKeys[heading],
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Text(
              heading,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      } else if (skippingOriginalContents) {
        continue;
      } else if (line.startsWith('- ')) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('• ', style: TextStyle(color: colors.primary)),
                Expanded(child: SelectableText(_plainText(line.substring(2)))),
              ],
            ),
          ),
        );
      } else {
        children.add(
          SelectableText(
            _plainText(line),
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.65),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}
