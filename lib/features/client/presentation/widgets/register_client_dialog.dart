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
  final _streetNameController = TextEditingController();
  final _streetNumberController = TextEditingController();
  final _postalCodeController = TextEditingController();
  final _cityController = TextEditingController();
  final _provinceController = TextEditingController();
  final _cnicController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _balanceController = TextEditingController();
  final _notesController = TextEditingController();

  String? _nameError;
  String? _phoneError;
  String? _addressError;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _streetNameController.dispose();
    _streetNumberController.dispose();
    _postalCodeController.dispose();
    _cityController.dispose();
    _provinceController.dispose();
    _cnicController.dispose();
    _shopNameController.dispose();
    _balanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    setState(() {
      _nameError = null;
      _phoneError = null;
      _addressError = null;
    });

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final street = _streetNameController.text.trim();
    final streetNum = _streetNumberController.text.trim();
    final postal = _postalCodeController.text.trim();
    final city = _cityController.text.trim();
    final province = _provinceController.text.trim();

    bool hasError = false;
    if (name.isEmpty) {
      _nameError = 'Customer name is required';
      hasError = true;
    }
    if (phone.isEmpty) {
      _phoneError = 'Phone number is required';
      hasError = true;
    }
    if (street.isEmpty || streetNum.isEmpty || postal.isEmpty || city.isEmpty || province.isEmpty) {
      _addressError = 'Street, number, postal code, city, and province are required for delivery';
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
        streetName: street,
        streetNumber: streetNum,
        postalCode: postal,
        city: city,
        province: province,
        email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
        cnic: _cnicController.text.trim().isEmpty ? null : _cnicController.text.trim(),
        shopName: _shopNameController.text.trim().isEmpty ? null : _shopNameController.text.trim(),
        balance: double.tryParse(_balanceController.text.trim()) ?? 0.0,
        notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      );

      ref.read(posControllerProvider.notifier).selectClient(newClient);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Customer registered: ${newClient.name}')),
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
              hintText: 'e.g. 632192245',
              controller: _phoneController,
              errorText: _phoneError,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            Text('Delivery Address *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[600])),
            if (_addressError != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_addressError!, style: const TextStyle(fontSize: 11, color: Colors.red)),
              ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppTextField(
                    label: 'Street Name *',
                    hintText: 'e.g. Main Street',
                    controller: _streetNameController,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppTextField(
                    label: 'Street No.',
                    hintText: 'e.g. 2B',
                    controller: _streetNumberController,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Postal Code',
                    hintText: '28500',
                    controller: _postalCodeController,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppTextField(
                    label: 'City *',
                    hintText: 'Madrid',
                    controller: _cityController,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Province',
              hintText: 'Madrid',
              controller: _provinceController,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Tax ID / CIF / NIF',
              hintText: 'e.g. B12345678',
              controller: _cnicController,
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Restaurant / Shop Name',
              hintText: 'e.g. Döner Kebab',
              controller: _shopNameController,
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
              label: 'Initial Balance',
              hintText: '0.00',
              controller: _balanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Notes',
              hintText: 'Additional delivery notes...',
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
