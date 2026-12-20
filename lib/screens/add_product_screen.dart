import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/theme/app_theme.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../providers/core_providers.dart';
import '../providers/inventory_provider.dart';
import '../widgets/stockroom_widgets.dart';
import 'product_list_screen.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  final Product? product;

  const AddProductScreen({super.key, this.product});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _quantityController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;

  int? _categoryId;
  File? _pickedImage;
  bool _busy = false;

  bool get _isEditing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _quantityController = TextEditingController(
      text: p != null ? '${p.quantity}' : '',
    );
    _priceController = TextEditingController(
      text: p != null ? p.price.toStringAsFixed(2) : '',
    );
    _descriptionController = TextEditingController(text: p?.description ?? '');
    _categoryId = p?.categoryId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
    );
    if (picked != null && mounted) {
      setState(() => _pickedImage = File(picked.path));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);

    try {
      final notifier = ref.read(productsProvider.notifier);

      final name = _nameController.text.trim();
      final qty = _quantityController.text.trim();
      final price = _priceController.text.trim();
      final desc = _descriptionController.text.trim();

      if (_isEditing) {
        await notifier.updateProduct(
          id: widget.product!.id,
          name: name,
          quantity: qty,
          price: price,
          description: desc,
          categoryId: _categoryId,
          image: _pickedImage,
        );
      } else {
        await notifier.createProduct(
          name: name,
          quantity: qty,
          price: price,
          description: desc,
          categoryId: _categoryId,
          image: _pickedImage,
        );
      }

      // Clear all fields after successful save
      if (mounted) {
        _nameController.clear();
        _quantityController.clear();
        _priceController.clear();
        _descriptionController.clear();

        setState(() {
          _categoryId = null;
          _pickedImage = null;
        });

        await showResultPopup(
          context,
          isSuccess: true,
          title: _isEditing ? 'Product Updated' : 'Product Added',
          message: _isEditing
              ? '"$name" has been updated successfully.'
              : '"$name" has been added to your inventory.',
        );
      }
    } catch (e) {
      if (mounted) {
        await showResultPopup(
          context,
          isSuccess: false,
          title: _isEditing ? 'Update Failed' : 'Add Product Failed',
          message: e.toString(),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _addCategoryInline() async {
    final created = await showAddCategoryDialog(context, ref);
    if (created != null && mounted) {
      setState(() => _categoryId = created.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final api = ref.watch(apiServiceProvider);
    final existingImageUrl = widget.product?.imagePath != null
        ? api.imageUrl(widget.product!.imagePath)
        : '';

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        elevation: 0,
        title: Text(
          _isEditing ? 'Edit Product' : 'Add Product',
          style: TextStyle(
            color: c.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Products',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProductListScreen()),
              );
            },
            icon: Icon(Icons.inventory_2_outlined, color: c.textPrimary),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Image upload card
              ElevatedSurfaceCard(
                borderRadius: 18,
                onTap: _busy ? null : _pickImage,
                padding: EdgeInsets.zero,
                child: SizedBox(
                  width: double.infinity,
                  height: 175,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: _pickedImage != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.file(_pickedImage!, fit: BoxFit.cover),
                              Positioned(
                                right: 10,
                                bottom: 10,
                                child: CircleAvatar(
                                  backgroundColor: c.primary,
                                  child: const Icon(
                                    Icons.edit_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : existingImageUrl.isNotEmpty
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                existingImageUrl,
                                headers: api.imageAuthHeaders,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const _ImagePickerPrompt(),
                              ),
                              Positioned(
                                right: 10,
                                bottom: 10,
                                child: CircleAvatar(
                                  backgroundColor: c.primary,
                                  child: const Icon(
                                    Icons.edit_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : const _ImagePickerPrompt(),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Product Name
              AppInputField(
                controller: _nameController,
                hintText: 'Product Name',
                prefixIcon: Icons.inventory_2_rounded,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter product name' : null,
              ),
              const SizedBox(height: 20),

              // Quantity and Price side by side
              Row(
                children: [
                  Expanded(
                    child: AppInputField(
                      controller: _quantityController,
                      hintText: 'Quantity',
                      prefixIcon: Icons.tag_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final parsed = int.tryParse(v?.trim() ?? '');
                        if (parsed == null || parsed < 0) return 'Valid qty';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: AppInputField(
                      controller: _priceController,
                      hintText: 'Price',
                      prefixIcon: Icons.attach_money_rounded,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (v) {
                        final parsed = double.tryParse(v?.trim() ?? '');
                        if (parsed == null || parsed < 0) return 'Valid price';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Category dropdown + inline Add Category button
              Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 12,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: DropdownButtonFormField<int?>(
                        key: ValueKey(
                          'category-$_categoryId-${categories.length}',
                        ),
                        initialValue:
                            categories.any((cat) => cat.id == _categoryId)
                            ? _categoryId
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          prefixIcon: Icon(
                            Icons.category_rounded,
                            color: c.textSecondary,
                            size: 21,
                          ),
                          hintText: 'Category (Optional)',
                          hintStyle: TextStyle(
                            fontSize: 14,
                            color: c.textSecondary,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('No Category'),
                          ),
                          ...categories.map(
                            (cat) => DropdownMenuItem<int?>(
                              value: cat.id,
                              child: Text(cat.name),
                            ),
                          ),
                        ],
                        onChanged: (value) =>
                            setState(() => _categoryId = value),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 54,
                    width: 54,
                    child: FilledButton(
                      onPressed: _addCategoryInline,
                      style: FilledButton.styleFrom(
                        backgroundColor: c.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: const Icon(Icons.add_rounded, size: 26),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Description box
              AppInputField(
                controller: _descriptionController,
                hintText: 'Description',
                prefixIcon: Icons.description_rounded,
                maxLines: 4,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 26),

              // Save Product button
              AppPrimaryButton(
                label: _isEditing ? 'Update Product' : 'Save Product',
                leadingIcon: Icons.save_rounded,
                busy: _busy,
                borderRadius: 16,
                height: 52,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImagePickerPrompt extends StatelessWidget {
  const _ImagePickerPrompt();

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_rounded, size: 46, color: c.primary),
        const SizedBox(height: 10),
        Text(
          'Tap to add product image',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: c.textSecondary,
          ),
        ),
      ],
    );
  }
}
