import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/catalog_repository.dart';
import '../models/models.dart';
import '../widgets/common.dart';

InputDecoration _dec(String label, IconData icon, {String? suffix}) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      suffixText: suffix,
      border: const OutlineInputBorder(),
    );

String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Обовʼязкове поле' : null;

Widget _saveButton(String text, VoidCallback onPressed) => Padding(
      padding: const EdgeInsets.only(top: 24),
      child: SizedBox(
        height: 48,
        child: FilledButton.icon(onPressed: onPressed, icon: const Icon(Icons.save), label: Text(text)),
      ),
    );

// ============================== CATEGORY ==============================

class CategoryForm extends StatefulWidget {
  final Category? category;
  const CategoryForm({super.key, this.category});

  @override
  State<CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<CategoryForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.category?.name);
  late final _desc = TextEditingController(text: widget.category?.description);

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final repo = CatalogRepository();
    final c = Category(id: widget.category?.id, name: _name.text.trim(), description: _desc.text.trim());
    final ok = await runSafe(context, () async {
      if (c.id == null) {
        await repo.addCategory(c);
      } else {
        await repo.updateCategory(c);
      }
    });
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.category == null ? 'Нова категорія' : 'Редагування категорії')),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(controller: _name, validator: _required, decoration: _dec('Назва *', Icons.category)),
              const SizedBox(height: 12),
              TextFormField(controller: _desc, maxLines: 3, decoration: _dec('Опис', Icons.notes)),
              _saveButton('Зберегти категорію', _save),
            ],
          ),
        ),
      );
}

// ============================== PRODUCT ==============================

class ProductForm extends StatefulWidget {
  final Product? product;
  final int? categoryId;
  const ProductForm({super.key, this.product, this.categoryId});

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final _form = GlobalKey<FormState>();
  final _repo = CatalogRepository();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _price = TextEditingController(
      text: widget.product == null ? '' : widget.product!.price.toStringAsFixed(2).replaceAll('.00', ''));
  late final _stock = TextEditingController(text: widget.product?.stock.toString());
  late int? _categoryId = widget.product?.categoryId ?? widget.categoryId;
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _repo.getCategories().then((c) {
      if (mounted) setState(() => _categories = c);
    }).catchError((Object e) {
      if (mounted) showError(context, e);
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _price, _stock]) {
      c.dispose();
    }
    super.dispose();
  }

  double? get _priceValue => double.tryParse(_price.text.trim().replaceAll(',', '.'));

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final old = widget.product;
    final p = Product(
      id: old?.id,
      name: _name.text.trim(),
      price: _priceValue!,
      categoryId: _categoryId!,
      stock: int.parse(_stock.text.trim()),
      createdAt: old?.createdAt ?? DateTime.now(),
    );
    final ok = await runSafe(context, () async {
      if (p.id == null) {
        await _repo.addProduct(p);
      } else {
        await _repo.updateProduct(p);
      }
    });
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.product == null ? 'Новий товар' : 'Редагування товару')),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(controller: _name, validator: _required, decoration: _dec('Назва *', Icons.label)),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _categories.any((c) => c.id == _categoryId) ? _categoryId : null,
                key: ValueKey(_categories.length),
                decoration: _dec('Категорія *', Icons.category),
                validator: (v) => v == null ? 'Оберіть категорію' : null,
                items: [
                  for (final c in _categories)
                    DropdownMenuItem(
                      value: c.id,
                      child: Row(children: [
                        CategoryAvatar(id: c.id, name: c.name, radius: 12),
                        const SizedBox(width: 8),
                        Text(c.name),
                      ]),
                    ),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                      validator: (v) => _priceValue == null ? 'Введіть ціну' : null,
                      decoration: _dec('Ціна *', Icons.sell, suffix: '₴'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stock,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) => int.tryParse(v ?? '') == null ? 'Введіть кількість' : null,
                      decoration: _dec('Залишок *', Icons.layers, suffix: 'шт.'),
                    ),
                  ),
                ],
              ),
              if (widget.product != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('Додано: ${fmtDate(widget.product!.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              _saveButton('Зберегти товар', _save),
            ],
          ),
        ),
      );
}
