import 'dart:async';

import 'package:depi_final_project/core/enums/medicine_form.dart';
import 'package:depi_final_project/core/theme/app_colors.dart';
import 'package:depi_final_project/core/theme/app_dimensions.dart';
import 'package:depi_final_project/core/theme/app_styles.dart';
import 'package:depi_final_project/core/widgets/buttons/primary_button.dart';
import 'package:depi_final_project/features/customer/pharmacy_details/data/models/pharmacy_inventory_item_model.dart';
import 'package:depi_final_project/features/pharmacy/logic/cubits/pharmacy_dashboard_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PharmacyInventoryFormSheet extends StatefulWidget {
  final PharmacyInventoryItemModel? existingItem;

  const PharmacyInventoryFormSheet({super.key, this.existingItem});

  static Future<bool?> show(
    BuildContext context, {
    PharmacyInventoryItemModel? existingItem,
  }) {
    final cubit = context.read<PharmacyDashboardCubit>();
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.radiusXLarge),
        ),
      ),
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: PharmacyInventoryFormSheet(existingItem: existingItem),
      ),
    );
  }

  @override
  State<PharmacyInventoryFormSheet> createState() =>
      _PharmacyInventoryFormSheetState();
}

class _PharmacyInventoryFormSheetState
    extends State<PharmacyInventoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _catalogSearchController;
  late final TextEditingController _nameController;
  late final TextEditingController _genericNameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _unitController;
  late final TextEditingController _priceController;
  late final TextEditingController _quantityController;

  late String _category;
  late MedicineForm _form;
  late bool _isAvailable;
  late bool _publicVisible;
  String _medicineId = '';

  Timer? _searchDebounce;
  bool _isSearchingCatalog = false;
  String? _catalogError;
  List<PharmacyInventoryItemModel> _catalogResults = const [];
  bool _isSubmitting = false;

  static const _categories = [
    'مسكنات وحرارة',
    'البرد والإنفلونزا',
    'مضادات حيوية',
    'فيتامينات ومناعة',
    'أدوية الجهاز الهضمي',
    'أدوية القلب',
    'أدوية الغدد',
    'العناية والجلدية',
    'جميع الأدوية',
  ];

  bool get _isEditing => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    _catalogSearchController = TextEditingController();
    _nameController = TextEditingController(text: item?.name ?? '');
    _genericNameController = TextEditingController(
      text: item?.genericName ?? '',
    );
    _descriptionController = TextEditingController(
      text: item?.description ?? '',
    );
    _unitController = TextEditingController(
      text: item?.unitDescription ?? '20 قرص',
    );
    _priceController = TextEditingController(
      text: item != null && item.price > 0 ? item.price.toString() : '',
    );
    _quantityController = TextEditingController(
      text: item != null ? item.quantity.toString() : '10',
    );
    _medicineId = item?.medicineId ?? '';
    _category = item != null && _categories.contains(item.category.trim())
        ? item.category.trim()
        : 'جميع الأدوية';
    _form = item?.form ?? MedicineForm.tablet;
    _isAvailable = item?.isAvailable ?? true;
    _publicVisible = item?.publicVisible ?? true;
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _catalogSearchController.dispose();
    _nameController.dispose();
    _genericNameController.dispose();
    _descriptionController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _onCatalogQueryChanged(String query) {
    _searchDebounce?.cancel();
    if (query.trim().length < 2) {
      setState(() {
        _catalogResults = const [];
        _catalogError = null;
        _isSearchingCatalog = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() {
        _isSearchingCatalog = true;
        _catalogError = null;
      });
      try {
        final results = await context
            .read<PharmacyDashboardCubit>()
            .searchCatalogMedicines(query);
        if (!mounted) return;
        setState(() {
          _catalogResults = results;
          _isSearchingCatalog = false;
        });
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _catalogResults = const [];
          _isSearchingCatalog = false;
          _catalogError = error.toString();
        });
      }
    });
  }

  void _applyCatalogSelection(PharmacyInventoryItemModel selected) {
    setState(() {
      _medicineId = selected.medicineId;
      _nameController.text = selected.name;
      _genericNameController.text = selected.genericName;
      _descriptionController.text = selected.description;
      _unitController.text = selected.unitDescription;
      if (selected.price > 0) {
        _priceController.text = selected.price.toStringAsFixed(2);
      }
      _form = selected.form;
      _category = _categories.contains(selected.category)
          ? selected.category
          : 'جميع الأدوية';
      _catalogResults = const [];
      _catalogSearchController.clear();
    });
  }

  Future<void> _submit() async {
    if (_formKey.currentState?.validate() != true || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    final cubit = context.read<PharmacyDashboardCubit>();
    final pharmacyId = cubit.state.pharmacyId ?? '';
    final price = double.parse(_priceController.text.trim());
    final quantity = int.parse(_quantityController.text.trim());
    final iconType = switch (_form) {
      MedicineForm.capsule => MedicineIconType.capsule,
      MedicineForm.syrup => MedicineIconType.syrup,
      _ => MedicineIconType.tablets,
    };

    final model = PharmacyInventoryItemModel(
      id: widget.existingItem?.id ?? '',
      pharmacyId: pharmacyId,
      medicineId: _medicineId,
      name: _nameController.text.trim(),
      genericName: _genericNameController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category,
      price: price,
      priceVerified: true,
      quantity: quantity,
      reservedQuantity: widget.existingItem?.reservedQuantity ?? 0,
      stockVerified: true,
      unitDescription: _unitController.text.trim(),
      form: _form,
      iconType: iconType,
      isAvailable: _isAvailable,
      publicVisible: _publicVisible,
      updatedAt: DateTime.now(),
    );

    final ok = _isEditing
        ? await cubit.updateInventoryItem(model)
        : await cubit.addInventoryItem(model);
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (ok) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reserved = widget.existingItem?.reservedQuantity ?? 0;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEditing
                            ? 'تعديل بيانات الدواء'
                            : 'إضافة دواء للمخزون',
                        style: AppTextStyles.headlineSmall.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (!_isEditing) ...[
                  TextField(
                    controller: _catalogSearchController,
                    onChanged: _onCatalogQueryChanged,
                    decoration: InputDecoration(
                      hintText:
                          'ابحث في قاعدة بيانات الأدوية المصرية (اختياري)...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _isSearchingCatalog
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                  if (_catalogError != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        _catalogError!,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  if (_catalogResults.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      constraints: const BoxConstraints(maxHeight: 180),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusMedium,
                        ),
                        border: Border.all(color: AppColors.border40),
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _catalogResults.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final option = _catalogResults[index];
                          return ListTile(
                            dense: true,
                            title: Text(
                              option.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${option.genericName} • ${option.price > 0 ? '${option.price.toStringAsFixed(2)} ج.م' : 'سعر يدوي'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(
                              Icons.add_circle_outline_rounded,
                              color: AppColors.primary,
                            ),
                            onTap: () => _applyCatalogSelection(option),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 14),
                ],

                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم الدواء التجاري',
                    hintText: 'مثال: Panadol Extra',
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'اسم الدواء مطلوب'
                      : null,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _genericNameController,
                  decoration: const InputDecoration(
                    labelText: 'المادة الفعالة (اختياري)',
                    hintText: 'مثال: Paracetamol + Caffeine',
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'السعر (ج.م)',
                        ),
                        validator: (value) {
                          final parsed = double.tryParse(value?.trim() ?? '');
                          if (parsed == null ||
                              !parsed.isFinite ||
                              parsed <= 0) {
                            return 'أدخل سعراً أكبر من 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _quantityController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'الكمية بالمخزون',
                          helperText: reserved > 0
                              ? 'الحد الأدنى (المحجوز): $reserved'
                              : null,
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 0) {
                            return 'أدخل كمية صحيحة';
                          }
                          if (parsed < reserved) {
                            return 'الحد الأدنى $reserved';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<MedicineForm>(
                        initialValue: _form,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'الشكل الصيدلاني',
                        ),
                        items: MedicineForm.values
                            .map(
                              (form) => DropdownMenuItem(
                                value: form,
                                child: Text(_formArabicLabel(form)),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) setState(() => _form = value);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _unitController,
                        decoration: const InputDecoration(
                          labelText: 'وصف العبوة',
                          hintText: 'مثال: 24 قرص',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'التصنيف الطبي'),
                  items: _categories
                      .map(
                        (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _descriptionController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'الوصف / الشركة المصنعة (اختياري)',
                  ),
                ),
                const SizedBox(height: 8),

                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('متاح للطلب'),
                  subtitle: const Text(
                    'يتوقف تلقائياً إذا نفدت الكمية المتاحة',
                  ),
                  value: _isAvailable,
                  activeTrackColor: AppColors.primary,
                  onChanged: (value) => setState(() => _isAvailable = value),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ظاهر للعملاء في البحث'),
                  value: _publicVisible,
                  activeTrackColor: AppColors.primary,
                  onChanged: (value) => setState(() => _publicVisible = value),
                ),

                const SizedBox(height: 14),
                PrimaryButton(
                  label: _isEditing ? 'حفظ التعديلات' : 'إضافة للمخزون',
                  isLoading: _isSubmitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formArabicLabel(MedicineForm form) => switch (form) {
    MedicineForm.tablet => 'أقراص',
    MedicineForm.capsule => 'كبسولات',
    MedicineForm.syrup => 'شراب',
    MedicineForm.injection => 'حقن',
    MedicineForm.cream => 'كريم',
    MedicineForm.ointment => 'مرهم',
    MedicineForm.drops => 'قطرة',
    MedicineForm.spray => 'بخاخ',
    MedicineForm.gel => 'جل',
    MedicineForm.powder => 'فوار / بودرة',
    MedicineForm.other => 'أخرى',
  };
}
