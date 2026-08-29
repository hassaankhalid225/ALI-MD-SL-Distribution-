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
      _nameError = 'El nombre del cliente es obligatorio';
      hasError = true;
    }
    if (phone.isEmpty) {
      _phoneError = 'El telefono es obligatorio';
      hasError = true;
    }
    if (street.isEmpty || streetNum.isEmpty || postal.isEmpty || city.isEmpty || province.isEmpty) {
      _addressError = 'Calle, número, código postal, ciudad y provincia son obligatorios para la entrega';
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
          SnackBar(content: Text('Cliente registrado: ${newClient.name}')),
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
      title: 'Registrar Nuevo Cliente',
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              label: 'Nombre Completo *',
              hintText: 'e.g. Juan Perez',
              controller: _nameController,
              errorText: _nameError,
              autofocus: true,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Telefono *',
              hintText: 'e.g. 632192245',
              controller: _phoneController,
              errorText: _phoneError,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            Text('Direccion de Entrega *', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[600])),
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
                    label: 'Calle *',
                    hintText: 'Calle rio tajuna',
                    controller: _streetNameController,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppTextField(
                    label: 'Numero',
                    hintText: 'n2',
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
                    label: 'Codigo Postal',
                    hintText: '28500',
                    controller: _postalCodeController,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppTextField(
                    label: 'Ciudad *',
                    hintText: 'Arganda del Rey',
                    controller: _cityController,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Provincia',
              hintText: 'Madrid',
              controller: _provinceController,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'CIF / NIF',
              hintText: 'e.g. 35202-1234567-1',
              controller: _cnicController,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Nombre de Negocio',
              hintText: 'e.g. Khan Traders',
              controller: _shopNameController,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Email (Opcional)',
              hintText: 'juan@ejemplo.com',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Saldo Inicial',
              hintText: '0.00',
              controller: _balanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Notas',
              hintText: 'Notas adicionales...',
              controller: _notesController,
              maxLines: 2,
            ),
          ],
        ),
      ),
      actions: [
        AppButton.ghost(
          label: 'Cancelar',
          onPressed: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 8),
        AppButton.primary(
          label: 'Registrar y Seleccionar',
          isLoading: _isLoading,
          onPressed: _handleRegister,
        ),
      ],
    );
  }
}
