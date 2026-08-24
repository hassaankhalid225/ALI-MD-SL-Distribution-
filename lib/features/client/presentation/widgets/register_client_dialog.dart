import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../pos/presentation/controllers/pos_controller.dart';
import '../controllers/client_controller.dart';

class RegisterClientDialog extends ConsumerStatefulWidget {
  const RegisterClientDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const RegisterClientDialog(),
    );
  }

  @override
  ConsumerState<RegisterClientDialog> createState() => _RegisterClientDialogState();
}

class _RegisterClientDialogState extends ConsumerState<RegisterClientDialog> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _cnicController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _cityController = TextEditingController();
  final _balanceController = TextEditingController();
  final _notesController = TextEditingController();

  String? _nameError;
  String? _phoneError;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cnicController.dispose();
    _shopNameController.dispose();
    _cityController.dispose();
    _balanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    setState(() {
      _nameError = null;
      _phoneError = null;
    });

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    bool hasError = false;
    if (name.isEmpty) {
      _nameError = 'Customer name is required';
      hasError = true;
    }
    if (phone.isEmpty) {
      _phoneError = 'Phone number is required';
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    setState(() => _isLoading = true);

    try {
      final clientNotifier = ref.read(clientListProvider.notifier);
      final newClient = await clientNotifier.registerClient(
        name: name,
        phoneNumber: phone,
        email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
        cnic: _cnicController.text.trim().isEmpty ? null : _cnicController.text.trim(),
        shopName: _shopNameController.text.trim().isEmpty ? null : _shopNameController.text.trim(),
        city: _cityController.text.trim().isEmpty ? null : _cityController.text.trim(),
        balance: double.tryParse(_balanceController.text.trim()) ?? 0.0,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );

      // Auto-select new client into POS controller without disturbing cart items!
      ref.read(posControllerProvider.notifier).selectClient(newClient);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registered client: ${newClient.name}')),
        );
      }
    } catch (e) {
      setState(() {
        _phoneError = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Register New Customer',
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              label: 'Full Name *',
              hintText: 'e.g. John Doe',
              controller: _nameController,
              errorText: _nameError,
              autofocus: true,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Phone Number *',
              hintText: 'e.g. 03001234567',
              controller: _phoneController,
              errorText: _phoneError,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'CNIC',
              hintText: 'e.g. 35202-1234567-1',
              controller: _cnicController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Shop / Business Name',
              hintText: 'e.g. Khan Traders',
              controller: _shopNameController,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'City',
              hintText: 'e.g. Lahore',
              controller: _cityController,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Email (Optional)',
              hintText: 'john@example.com',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Address (Optional)',
              hintText: 'City / Street Address',
              controller: _addressController,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Opening Balance',
              hintText: '0.00',
              controller: _balanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Notes',
              hintText: 'Any additional notes...',
              controller: _notesController,
              maxLines: 2,
            ),
          ],
        ),
      ),
      actions: [
        AppButton.ghost(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 8),
        AppButton.primary(
          label: 'Register & Select',
          isLoading: _isLoading,
          onPressed: _handleRegister,
        ),
      ],
    );
  }
}
