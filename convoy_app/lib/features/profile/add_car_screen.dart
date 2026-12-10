import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/pick_photo.dart';
import 'package:convoy_app/core/utils/validators.dart';
import 'package:convoy_app/core/widgets/custom_text_field.dart';
import 'package:convoy_app/core/widgets/local_photo.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/features/profile/garage.dart';

class AddCarScreen extends StatefulWidget {
  const AddCarScreen({super.key});

  @override
  State<AddCarScreen> createState() => _AddCarScreenState();
}

class _AddCarScreenState extends State<AddCarScreen> {
  final _formKey = GlobalKey<FormState>();
  final _brand = TextEditingController();
  final _model = TextEditingController();
  final _variant = TextEditingController();
  final _year = TextEditingController();
  final _cc = TextEditingController();
  final _hp = TextEditingController();
  final _nm = TextEditingController();
  String? _photoPath;
  bool _saving = false;

  @override
  void dispose() {
    _brand.dispose();
    _model.dispose();
    _variant.dispose();
    _year.dispose();
    _cc.dispose();
    _hp.dispose();
    _nm.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final path = await pickPhoto(context);
    if (!mounted || path == null) {
      return;
    }
    setState(() => _photoPath = path);
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }
    if (carAlreadyAdded(_brand.text, _model.text, _variant.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You already added this car.')),
      );
      return;
    }
    setState(() => _saving = true);
    final message = await addCar(
      brand: _brand.text.trim(),
      model: _model.text.trim(),
      variant: _variant.text.trim(),
      year: int.parse(_year.text.trim()),
      engineCc: int.parse(_cc.text.trim()),
      hp: int.parse(_hp.text.trim()),
      nm: int.parse(_nm.text.trim()),
      photoPath: _photoPath,
    );
    if (!mounted) {
      return;
    }
    if (message != null) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    context.pop('car');
  }

  @override
  Widget build(BuildContext context) {
    final maxYear = DateTime.now().year + 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Add a car')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: _pick,
                  child: Container(
                    height: 160,
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1C1E),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: LocalPhoto(
                      path: _photoPath,
                      fallback: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(CupertinoIcons.camera),
                          SizedBox(height: 6),
                          Text('Add one photo'),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'One photo. Tap again to replace it.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _brand,
                  label: 'Brand',
                  hint: 'Honda',
                  textCapitalization: TextCapitalization.words,
                  validator: (value) =>
                      Validators.requiredField(value, 'brand'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _model,
                  label: 'Model',
                  hint: 'Accord',
                  textCapitalization: TextCapitalization.words,
                  validator: (value) =>
                      Validators.requiredField(value, 'model'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _variant,
                  label: 'Variant',
                  hint: 'CP2 2.4L',
                  validator: (value) =>
                      Validators.requiredField(value, 'variant'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _year,
                  label: 'Year',
                  hint: '2014',
                  keyboardType: TextInputType.number,
                  validator: (value) => Validators.wholeNumber(
                    value,
                    'Year',
                    min: 1950,
                    max: maxYear,
                  ),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _cc,
                  label: 'Engine CC',
                  hint: '2400',
                  keyboardType: TextInputType.number,
                  validator: (value) => Validators.wholeNumber(
                    value,
                    'Engine CC',
                    min: 50,
                    max: 10000,
                  ),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _hp,
                  label: 'HP',
                  hint: '177',
                  keyboardType: TextInputType.number,
                  validator: (value) =>
                      Validators.wholeNumber(value, 'HP', min: 1, max: 3000),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _nm,
                  label: 'NM',
                  hint: '223',
                  keyboardType: TextInputType.number,
                  validator: (value) =>
                      Validators.wholeNumber(value, 'NM', min: 1, max: 5000),
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: 'Save car',
                  isLoading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
