part of 'account_production_table.dart';

extension _AccountProductionTableParts on _AccountProductionTableState {
  void _showHeadsDropdown(BuildContext context, ProductionRecord record, ProductionProvider provider) {
    final availableHeads = provider.settings.availableHeads;
    final RenderBox? button = context.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;

    if (button == null || overlay == null) return;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(button.size.bottomRight(Offset.zero), ancestor: overlay),
      ),
      Offset.zero & overlay.size,
    );

    showMenu<int>(
      context: context,
      position: position,
      items: availableHeads.map((heads) {
        final isSelected = heads == record.heads;
        return PopupMenuItem<int>(
          value: heads,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$heads Heads',
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? AppTheme.primaryBlue : AppTheme.textPrimary(context),
                ),
              ),
              if (isSelected)
                const Icon(Icons.check_rounded, size: 16, color: AppTheme.primaryBlue),
            ],
          ),
        );
      }).toList(),
    ).then((newHeads) {
      if (newHeads != null && newHeads != record.heads) {
        final calc = CalculationEngine.calculate(
          totalStitch: record.totalStitch,
          rate: record.rate,
          heads: newHeads,
          stitchDivider: provider.settings.stitchDivider,
          formulaMode: provider.settings.stitchFormulaMode,
          calculationMethod: record.calculationMethod,
          meter: record.meter,
          pieces: record.pieces,
        );
        provider.updateRecordDirect(
          record.copyWith(
            heads: newHeads,
            amount: calc.amount,
            finalAmount: calc.finalAmount,
          ),
        );
        widget.onRecordChanged?.call();
      }
    });
  }

}
