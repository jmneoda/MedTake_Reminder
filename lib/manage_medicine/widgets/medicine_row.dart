import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../medicine_model.dart';

/// Column sizes shared by the table header and every row.
class MedicineColumns {
  static const name = 15;
  static const mg = 7;
  static const qty = 6;
  static const expiry = 11;
}

/// The header of the medicine table: Name, Mg, Qty, Expiry.
class MedicineTableHeader extends StatelessWidget {
  const MedicineTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(fontSize: 12, color: context.colors.muted);

    return Row(
      children: [
        Expanded(flex: MedicineColumns.name, child: Text('Name', style: style)),
        Expanded(flex: MedicineColumns.mg, child: Text('Mg', style: style)),
        Expanded(flex: MedicineColumns.qty, child: Text('Qty', style: style)),
        Expanded(
          flex: MedicineColumns.expiry,
          child: Text('Expiry', style: style),
        ),
      ],
    );
  }
}

/// One medicine: its details, then the Edit and Delete buttons.
class MedicineRow extends StatelessWidget {
  const MedicineRow({
    super.key,
    required this.medicine,
    required this.onEdit,
    required this.onDelete,
  });

  final Medicine medicine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final m = medicine;

    final warnStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: c.error,
    );
    const normalStyle = TextStyle(fontSize: 13);

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.line)),
      ),
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: MedicineColumns.name,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        m.brand,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: MedicineColumns.mg,
                child: Text('${m.mg}', style: normalStyle),
              ),
              Expanded(
                flex: MedicineColumns.qty,
                child: Text(
                  '${m.quantity}',
                  style: m.isOutOfStock ? warnStyle : normalStyle,
                ),
              ),
              Expanded(
                flex: MedicineColumns.expiry,
                child: Text(
                  m.expiryLabel,
                  style: m.isExpiringSoon ? warnStyle : normalStyle,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Semantics(
                  label: 'Edit ${m.name}',
                  child: OutlinedButton(
                    onPressed: onEdit,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(64, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: buttonShape,
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  label: 'Delete ${m.name}',
                  child: TextButton(
                    onPressed: onDelete,
                    style: TextButton.styleFrom(
                      backgroundColor: c.errorBg,
                      foregroundColor: c.error,
                      minimumSize: const Size(64, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      shape: buttonShape,
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}