import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/auth_card.dart';
import '../core/widgets/auth_text_field.dart';
import 'medicine_model.dart';
import 'medicine_provider.dart';
import 'medicine_validators.dart';

/// New Item (when [medicine] is null) or Edit Medicine (when it is given).
class MedicineFormScreen extends StatefulWidget {
  const MedicineFormScreen({super.key, this.medicine});

  final Medicine? medicine;

  @override
  State<MedicineFormScreen> createState() => _MedicineFormScreenState();
}

class _MedicineFormScreenState extends State<MedicineFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _mgController = TextEditingController();
  final _quantityController = TextEditingController();
  final _expiryController = TextEditingController();

  String? _type;
  DateTime? _expiry;
  String? _saveError;
  String? _saveSuccess;
  bool _isSaving = false;

  bool get _isEdit => widget.medicine != null;

  @override
  void initState() {
    super.initState();
    final m = widget.medicine;
    if (m != null) {
      _nameController.text = m.name;
      _brandController.text = m.brand;
      _mgController.text = '${m.mg}';
      _quantityController.text = '${m.quantity}';
      _type = Medicine.types.contains(m.type) ? m.type : Medicine.types.first;
      _expiry = m.expiryDate;
      _expiryController.text = m.expiryLabel;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _mgController.dispose();
    _quantityController.dispose();
    _expiryController.dispose();
    super.dispose();
  }

  /// The calendar. Only future dates can be chosen.
  Future<void> _pickDate() async {
    FocusScope.of(context).unfocus();

    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    var initial = _expiry ?? tomorrow;
    if (initial.isBefore(tomorrow)) initial = tomorrow;

    final picked = await showDatePicker(
      context: context,
      useRootNavigator: false,
      initialDate: initial,
      firstDate: tomorrow,
      lastDate: DateTime(now.year + 20, 12, 31),
      helpText: 'Expiration date',
      builder: (context, child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: child!,
      ),
    );
    if (picked == null) return;

    setState(() {
      _expiry = picked;
      _expiryController.text = Medicine.formatDate(picked);
    });
  }

  Future<void> _save() async {
    if (_isSaving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final inventory = context.read<MedicineProvider>();

    final name = _nameController.text.trim();
    final brand = _brandController.text.trim();
    final mg = int.parse(_mgController.text.trim());
    final quantity = int.parse(_quantityController.text.trim());
    setState(() {
      _isSaving = true;
      _saveError = null;
      _saveSuccess = null;
    });

    final bool saved;
    if (_isEdit) {
      saved = await inventory.updateMedicine(
        widget.medicine!.copyWith(
          name: name,
          brand: brand,
          type: _type,
          mg: mg,
          quantity: quantity,
          expiryDate: _expiry,
        ),
      );
    } else {
      saved = await inventory.addMedicine(
        name: name,
        brand: brand,
        type: _type!,
        mg: mg,
        quantity: quantity,
        expiryDate: _expiry!,
      );
    }

    if (!mounted) return;
    if (!saved) {
      setState(() {
        _isSaving = false;
        _saveError =
            inventory.errorMessage ??
            'Could not save your medicine. Try again.';
      });
      return;
    }

    final message = _isEdit
        ? 'Medicine updated successfully'
        : 'Medicine added successfully';
    setState(() {
      _isSaving = false;
      _saveSuccess = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final digitsOnly = [FilteringTextInputFormatter.digitsOnly];

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Medicine' : 'New Item')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            children: [
              AppCard(
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    children: [
                  AuthTextField(
                    label: 'Medicine name',
                    hint: 'Paracetamol',
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        MedicineValidators.required(v, 'Please enter the name'),
                  ),
                  const SizedBox(height: 12),
                  AuthTextField(
                    label: 'Brand',
                    hint: 'Biogesic',
                    controller: _brandController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    validator: (v) => MedicineValidators.required(
                      v,
                      'Please enter the brand',
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Type (drop-down)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Type',
                        style: TextStyle(fontSize: 12, color: c.muted),
                      ),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<String>(
                        initialValue: _type,
                        isExpanded: true,
                        menuMaxHeight: 200,
                        borderRadius: BorderRadius.circular(12),
                        dropdownColor: c.card,
                        style: TextStyle(fontSize: 16, color: c.text),
                        icon: Icon(Icons.keyboard_arrow_down, color: c.muted),
                        decoration: const InputDecoration(
                          hintText: 'Select type',
                        ),
                        items: [
                          for (final type in Medicine.types)
                            DropdownMenuItem(value: type, child: Text(type)),
                        ],
                        onChanged: (value) => setState(() => _type = value),
                        validator: (v) =>
                            v == null ? 'Please choose a type' : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Strength and quantity side by side
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AuthTextField(
                          label: 'Strength (mg)',
                          hint: '500',
                          controller: _mgController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          inputFormatters: digitsOnly,
                          validator: (v) =>
                              MedicineValidators.positiveNumber(v, 'strength'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AuthTextField(
                          label: 'Quantity',
                          hint: '20',
                          controller: _quantityController,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          inputFormatters: digitsOnly,
                          validator: (v) =>
                              MedicineValidators.positiveNumber(v, 'quantity'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Expiration date (opens the calendar)
                  AuthTextField(
                    label: 'Expiration date',
                    hint: 'Select from calendar',
                    controller: _expiryController,
                    readOnly: true,
                    onTap: _pickDate,
                    suffixIcon: IconButton(
                      tooltip: 'Open calendar',
                      icon: Icon(
                        Icons.calendar_month_outlined,
                        color: c.primary,
                      ),
                      onPressed: _pickDate,
                    ),
                    validator: (_) => MedicineValidators.expiry(_expiry),
                  ),
                  const SizedBox(height: 18),

                  if (_saveError != null) ...[
                    AuthErrorMessage(message: _saveError!),
                    const SizedBox(height: 12),
                  ],
                  ElevatedButton(
                    onPressed: _isSaving
                        ? null
                        : _saveSuccess == null
                        ? _save
                        : () => Navigator.of(context).pop(_saveSuccess),
                    child: Text(
                      _saveSuccess == null
                          ? (_isEdit ? 'Update' : 'Save')
                          : 'Done',
                    ),
                  ),
                  if (_isEdit) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
