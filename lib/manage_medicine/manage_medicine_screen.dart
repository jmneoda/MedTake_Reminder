import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/app_snack_bar.dart';
import '../core/widgets/app_success_banner.dart';
import '../core/widgets/auth_card.dart';
import 'medicine_form_screen.dart';
import 'medicine_model.dart';
import 'medicine_provider.dart';
import 'widgets/medicine_row.dart';

/// The Inventory tab: the medicine table with New Item, Edit, and Delete.
class ManageMedicineScreen extends StatefulWidget {
  const ManageMedicineScreen({super.key});

  @override
  State<ManageMedicineScreen> createState() => _ManageMedicineScreenState();
}

class _ManageMedicineScreenState extends State<ManageMedicineScreen> {
  String? _successMessage;

  Future<void> _openForm(BuildContext context, {Medicine? medicine}) async {
    setState(() => _successMessage = null);
    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => MedicineFormScreen(medicine: medicine)),
    );
    if (!mounted || message == null) return;
    setState(() => _successMessage = message);
  }

  Future<void> _confirmDelete(BuildContext context, Medicine medicine) async {
    final provider = context.read<MedicineProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final colors = context.colors;
    final errorColor = context.colors.error;

    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: AlertDialog(
          title: const Text('Delete medicine?'),
          content: Text(
            'Delete ${medicine.name}? Its alarms will also be removed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: errorColor),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;

    final deleted = await provider.deleteMedicine(medicine);
    if (!context.mounted) return;
    showAppSnackBar(
      messenger: messenger,
      colors: colors,
      message: deleted
          ? '${medicine.name} deleted'
          : provider.errorMessage ?? 'Could not delete the medicine.',
      type: deleted ? AppSnackBarType.success : AppSnackBarType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final inventory = context.watch<MedicineProvider>();
    final medicines = inventory.medicines;
    final c = context.colors;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        children: [
          const Text(
            'Inventory',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          if (_successMessage != null && inventory.errorMessage == null)
            AppSuccessBanner(message: _successMessage!),
          ElevatedButton.icon(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add),
            label: const Text('New Item'),
          ),
          if (inventory.errorMessage != null)
            AuthErrorMessage(message: inventory.errorMessage!),
          const SizedBox(height: 14),
          if (medicines.isEmpty)
            AppCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 44,
                      color: c.primary,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'No medicines yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap New Item to add your first medicine.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.muted),
                    ),
                  ],
                ),
              ),
            )
          else
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const MedicineTableHeader(),
                  const SizedBox(height: 8),
                  for (final medicine in medicines)
                    MedicineRow(
                      medicine: medicine,
                      onEdit: () => _openForm(context, medicine: medicine),
                      onDelete: () => _confirmDelete(context, medicine),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
