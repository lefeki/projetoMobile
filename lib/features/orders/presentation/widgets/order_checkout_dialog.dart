import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/delivery_address.dart';
import '../../data/via_cep_service.dart';

class OrderCheckoutDialog extends StatefulWidget {
  const OrderCheckoutDialog({
    super.key,
    required this.itemCount,
    required this.totalPrice,
  });

  final int itemCount;
  final double totalPrice;

  @override
  State<OrderCheckoutDialog> createState() => _OrderCheckoutDialogState();
}

class _OrderCheckoutDialogState extends State<OrderCheckoutDialog> {
  final _formKey = GlobalKey<FormState>();
  final _viaCepService = ViaCepService();
  final _cepController = TextEditingController();
  final _streetController = TextEditingController();
  final _numberController = TextEditingController();
  final _neighborhoodController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _complementController = TextEditingController();

  bool _isLoadingCep = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _cepController.dispose();
    _streetController.dispose();
    _numberController.dispose();
    _neighborhoodController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _complementController.dispose();
    super.dispose();
  }

  Future<void> _searchCep() async {
    final cep = _cepController.text.trim();
    setState(() => _isLoadingCep = true);

    try {
      final address = await _viaCepService.lookupCep(cep);
      if (!mounted) return;
      _streetController.text = address.street;
      _neighborhoodController.text = address.neighborhood;
      _cityController.text = address.city;
      _stateController.text = address.state;
      _cepController.text = address.cep;
    } on ViaCepException catch (error) {
      _showMessage(error.message, isError: true);
    } catch (_) {
      _showMessage('Nao foi possivel buscar o CEP.', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoadingCep = false);
      }
    }
  }

  void _submit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() => _isSubmitting = true);

    final address = DeliveryAddress(
      cep: _cepController.text.trim(),
      street: _streetController.text.trim(),
      number: _numberController.text.trim(),
      neighborhood: _neighborhoodController.text.trim(),
      city: _cityController.text.trim(),
      state: _stateController.text.trim(),
      complement: _complementController.text.trim(),
    );

    Navigator.of(context).pop(address);
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? Colors.red.shade700 : AppTheme.espresso,
        content: Text(message),
      ),
    );
  }

  String? _requiredValidator(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return 'Informe $label.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Endereco de entrega'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.itemCount} item(ns) - R\$ ${widget.totalPrice.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppTheme.warmGray,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _cepController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'CEP',
                          hintText: '00000-000',
                        ),
                        validator: (value) => _requiredValidator(value, 'o CEP'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 56,
                      child: OutlinedButton(
                        onPressed: _isLoadingCep ? null : _searchCep,
                        child: Text(_isLoadingCep ? 'Buscando...' : 'Buscar CEP'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _streetController,
                  decoration: const InputDecoration(labelText: 'Rua'),
                  validator: (value) => _requiredValidator(value, 'a rua'),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _numberController,
                        decoration: const InputDecoration(labelText: 'Numero'),
                        validator: (value) => _requiredValidator(value, 'o numero'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _complementController,
                        decoration: const InputDecoration(
                          labelText: 'Complemento',
                          hintText: 'Opcional',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _neighborhoodController,
                  decoration: const InputDecoration(labelText: 'Bairro'),
                  validator: (value) => _requiredValidator(value, 'o bairro'),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _cityController,
                        decoration: const InputDecoration(labelText: 'Cidade'),
                        validator: (value) => _requiredValidator(value, 'a cidade'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 100,
                      child: TextFormField(
                        controller: _stateController,
                        decoration: const InputDecoration(labelText: 'UF'),
                        validator: (value) => _requiredValidator(value, 'a UF'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(_isSubmitting ? 'Salvando...' : 'Confirmar pedido'),
        ),
      ],
    );
  }
}
