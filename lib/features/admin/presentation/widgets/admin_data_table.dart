import 'package:flutter/material.dart';

/// Définition d'une colonne du tableau administratif.
class AdminTableColumn {
  final String label;
  final double? width;
  final TextAlign alignment;
  final bool sortable;

  const AdminTableColumn({
    required this.label,
    this.width,
    this.alignment = TextAlign.left,
    this.sortable = false,
  });
}

/// Tableau administratif adaptatif.
///
/// Sur téléphone, chaque ligne devient une carte verticale afin d'éviter
/// de compresser un tableau large ou d'imposer un défilement horizontal.
/// Sur tablette et ordinateur, le tableau conserve ses colonnes.
class AdminDataTable extends StatelessWidget {
  final List<AdminTableColumn> columns;
  final List<List<Widget>> rows;
  final List<Widget>? actions;
  final bool isLoading;
  final String emptyMessage;
  final void Function(int columnIndex)? onSort;
  final int? sortColumnIndex;
  final bool? sortAscending;
  final void Function(int rowIndex)? onRowTap;

  const AdminDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.actions,
    this.isLoading = false,
    this.emptyMessage = 'Aucune donnée disponible',
    this.onSort,
    this.sortColumnIndex,
    this.sortAscending,
    this.onRowTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colors = Theme.of(context).colorScheme;
        final mobile = constraints.maxWidth < 720;

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: mobile
                ? _buildMobileContent(context)
                : _buildDesktopContent(context, constraints.maxWidth),
          ),
        );
      },
    );
  }

  Widget _buildMobileContent(BuildContext context) {
    if (isLoading) return _buildLoadingState(context);
    if (rows.isEmpty) return _buildEmptyState(context);

    return Column(
      children: [
        for (var index = 0; index < rows.length; index++)
          _buildMobileRow(context, rows[index], index),
      ],
    );
  }

  Widget _buildMobileRow(
    BuildContext context,
    List<Widget> cells,
    int rowIndex,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final visibleCellCount = cells.length < columns.length
        ? cells.length
        : columns.length;

    return Material(
      color: colors.surface,
      child: InkWell(
        onTap: onRowTap == null ? null : () => onRowTap!(rowIndex),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: colors.outlineVariant.withValues(alpha: 0.65),
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < visibleCellCount; index++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: index == visibleCellCount - 1 && actions == null
                        ? 0
                        : 10,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 104,
                        child: Text(
                          columns[index].label,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: cells[index]),
                    ],
                  ),
                ),
              if (actions != null && actions!.isNotEmpty) ...[
                if (visibleCellCount > 0)
                  Divider(height: 18, color: colors.outlineVariant),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.end,
                    children: actions!,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopContent(BuildContext context, double availableWidth) {
    final tableWidth = availableWidth < 720 ? 720.0 : availableWidth;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: tableWidth,
        child: Column(
          children: [
            _buildHeader(context),
            Divider(
              height: 1,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            if (isLoading)
              _buildLoadingState(context)
            else if (rows.isEmpty)
              _buildEmptyState(context)
            else
              _buildRows(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      color: colors.surfaceContainerHigh,
      child: Row(
        children: [
          ...columns.asMap().entries.map((entry) {
            return _buildHeaderCell(
              context,
              entry.value,
              entry.key,
            );
          }),
          if (actions != null)
            SizedBox(
              width: 80,
              child: Text(
                'Actions',
                textAlign: TextAlign.right,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(
    BuildContext context,
    AdminTableColumn column,
    int index,
  ) {
    final isSorted = sortColumnIndex == index;
    final colors = Theme.of(context).colorScheme;
    final content = InkWell(
      onTap: column.sortable ? () => onSort?.call(index) : null,
      child: Row(
        mainAxisAlignment: column.alignment == TextAlign.right
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          Flexible(
            child: Text(
              column.label.toUpperCase(),
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                    color: isSorted ? colors.primary : colors.onSurfaceVariant,
                  ),
            ),
          ),
          if (column.sortable) ...[
            const SizedBox(width: 4),
            Icon(
              isSorted
                  ? ((sortAscending ?? true)
                      ? Icons.arrow_upward
                      : Icons.arrow_downward)
                  : Icons.unfold_more,
              size: 14,
              color: isSorted ? colors.primary : colors.onSurfaceVariant,
            ),
          ],
        ],
      ),
    );

    if (column.width != null) {
      return SizedBox(width: column.width, child: content);
    }
    return Expanded(child: content);
  }

  Widget _buildRows(BuildContext context) {
    return Column(
      children: rows.asMap().entries.map((entry) {
        return _buildRow(context, entry.value, entry.key);
      }).toList(),
    );
  }

  Widget _buildRow(
    BuildContext context,
    List<Widget> cells,
    int rowIndex,
  ) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onRowTap == null ? null : () => onRowTap!(rowIndex),
      hoverColor: colors.surfaceContainerHigh,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
        child: Row(
          children: [
            ...cells.asMap().entries.map((entry) {
              if (entry.key >= columns.length) {
                return Expanded(child: entry.value);
              }
              final column = columns[entry.key];
              if (column.width != null) {
                return SizedBox(width: column.width, child: entry.value);
              }
              return Expanded(child: entry.value);
            }),
            if (actions != null)
              SizedBox(
                width: 80,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 4,
                    children: actions!,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: CircularProgressIndicator(
          color: colors.primary,
          strokeWidth: 2,
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 36,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
