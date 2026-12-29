import 'package:flutter/material.dart';

import '../data/inventory_repository.dart';

class AddProductScreen extends StatefulWidget {
  final Map<String, dynamic>? existing;
  const AddProductScreen({super.key, this.existing});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = InventoryRepository();

  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _priceController = TextEditingController();

  List<Map<String, dynamic>> _categories = [];

  int? _selectedCategory;
  String _selectedUnit = 'unidades';
  String _selectedLocation = 'Despensa';
  DateTime? _expiryDate;

  bool _loadingCategories = true;
  bool _saving = false;

  final List<String> _units = [
    'unidades',
    'gramos',
    'kilogramos',
    'mililitros',
    'litros',
  ];

  List<String> _locations = [];

  @override
  void initState() {
    super.initState();
    final i = widget.existing;
    if (i != null) {
      _nameController.text = i['name'];
      _quantityController.text = i['quantity'].toString();
      _priceController.text = i['purchase_unit_price']?.toString() ?? '';
      _selectedCategory = i['category_id'];
      _selectedUnit = i['unit'];
      _selectedLocation = i['location'];
      _expiryDate = DateTime.tryParse(i['expiry_date'] ?? '');
    }
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      _locations = await _repository.locations();
      final categories = await _repository.getCategories();

      if (!mounted) return;

      setState(() {
        _categories = categories;
        _loadingCategories = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loadingCategories = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al cargar categorías: $e')));
    }
  }

  Future<void> _selectExpiryDate() async {
    final today = DateTime.now();

    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? today,
      firstDate: DateTime(1900),
      lastDate: DateTime(today.year + 10),
      helpText: 'Selecciona el vencimiento',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );

    if (mounted && selectedDate != null) {
      setState(() => _expiryDate = selectedDate);
    }
  }

  Future<void> _saveProduct() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una categoría.')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      await _repository.saveProduct(
        existing: widget.existing,
        name: _nameController.text.trim(),
        categoryId: _selectedCategory!,
        unit: _selectedUnit,
        quantity: double.parse(
          _quantityController.text.trim().replaceAll(',', '.'),
        ),
        location: _selectedLocation,
        expiryDate: _expiryDate,
        purchaseUnitPrice: _priceController.text.trim().isEmpty
            ? null
            : int.parse(_priceController.text.trim()),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Producto guardado.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo registrar el producto: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? 'Añadir producto' : 'Editar lote',
        ),
      ),
      body: _loadingCategories
          ? const Center(child: CircularProgressIndicator())
          : _categories.isEmpty
          ? const Center(child: Text('No se encontraron categorías.'))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Información del producto',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.existing == null
                        ? 'Registra lo que tienes actualmente en tu hogar.'
                        : 'El nombre y la categoría se aplican a todo el producto. La cantidad y el precio solo cambian en este lote. Los pagos se conservan.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),

                  // Nombre
                  const Text('Nombre del producto'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Ej. Leche, arroz, jabón...',
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Ingresa el nombre del producto.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),

                  // Categoría
                  const Text('Categoría'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: _selectedCategory,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    hint: const Text('Selecciona una categoría'),
                    items: _categories.map((category) {
                      return DropdownMenuItem<int>(
                        value: category['id'] as int,
                        child: Text(category['name'] as String),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() => _selectedCategory = value);
                    },
                  ),
                  const SizedBox(height: 18),

                  // Cantidad y unidad
                  const Text('Cantidad disponible'),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _quantityController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            hintText: 'Ej. 2',
                            prefixIcon: Icon(Icons.numbers),
                          ),
                          validator: (value) {
                            final quantity = double.tryParse(
                              (value ?? '').trim().replaceAll(',', '.'),
                            );

                            if (quantity == null ||
                                !quantity.isFinite ||
                                quantity <= 0) {
                              return 'Ingresa una cantidad válida.';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedUnit,
                          decoration: const InputDecoration(
                            labelText: 'Unidad',
                          ),
                          items: _units.map((unit) {
                            return DropdownMenuItem(
                              value: unit,
                              child: Text(
                                unit,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _selectedUnit = value);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Ubicación
                  const Text('Ubicación'),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _selectedLocation,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    items: _locations.map((location) {
                      return DropdownMenuItem(
                        value: location,
                        child: Text(location),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedLocation = value);
                      }
                    },
                  ),
                  const SizedBox(height: 18),

                  // Vencimiento
                  const Text('Fecha de vencimiento'),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _selectExpiryDate,
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(
                      _expiryDate == null
                          ? 'Seleccionar fecha (opcional)'
                          : '${_expiryDate!.day.toString().padLeft(2, '0')}/'
                                '${_expiryDate!.month.toString().padLeft(2, '0')}/'
                                '${_expiryDate!.year}',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                  if (_expiryDate != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          setState(() => _expiryDate = null);
                        },
                        child: const Text('Quitar fecha'),
                      ),
                    ),
                  const SizedBox(height: 18),

                  // Precio
                  const Text('Precio unitario (COP)'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      hintText: 'Ej. 2500',
                      prefixIcon: Icon(Icons.attach_money),
                      helperText: 'Opcional. Precio por unidad seleccionada.',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return null;
                      }

                      final price = int.tryParse(value.trim());

                      if (price == null || price < 0) {
                        return 'Ingresa un precio válido en pesos.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 30),

                  // Guardar
                  SizedBox(
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _saving ? null : _saveProduct,
                      icon: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        _saving ? 'Guardando...' : 'Guardar producto',
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}
