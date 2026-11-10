import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/format.dart';
import 'package:convoy_app/core/utils/validators.dart';
import 'package:convoy_app/core/widgets/custom_text_field.dart';
import 'package:convoy_app/core/widgets/primary_button.dart';
import 'package:convoy_app/features/convoy/convoy_screen.dart';
import 'package:convoy_app/features/trip/trip_screen.dart';

// Form that adds one trip to mockTrips.
class PlanTripScreen extends StatefulWidget {
  const PlanTripScreen({super.key});

  @override
  State<PlanTripScreen> createState() => _PlanTripScreenState();
}

class _PlanTripScreenState extends State<PlanTripScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _destinationController = TextEditingController();
  final _stopController = TextEditingController();
  final List<String> _stops = [];
  DateTime _date = dateOnly(DateTime.now().add(const Duration(days: 7)));
  String? _convoyId;
  String? _convoyError;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _destinationController.dispose();
    _stopController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: dateOnly(DateTime.now()),
      lastDate: dateOnly(DateTime.now()).add(const Duration(days: 365)),
    );
    if (picked == null) {
      return;
    }
    setState(() => _date = dateOnly(picked));
  }

  void _addStop() {
    final text = _stopController.text.trim();
    if (text.isEmpty) {
      return;
    }
    setState(() {
      _stops.add(text);
      _stopController.clear();
    });
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    final formOk = form != null && form.validate();
    if (_convoyId == null) {
      setState(() => _convoyError = 'Choose a convoy.');
    }
    if (!formOk || _convoyId == null) {
      return;
    }

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) {
      return;
    }

    mockTrips.insert(
      0,
      Trip(
        id: const Uuid().v4(),
        name: _nameController.text.trim(),
        destination: _destinationController.text.trim(),
        date: formatDate(_date),
        status: 'Upcoming',
        stops: List<String>.from(_stops),
        convoyId: _convoyId!,
      ),
    );
    context.pop('planned');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plan a trip')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Where are you going?',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Add the destination and any stops on the way.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  controller: _nameController,
                  label: 'Trip name',
                  hint: 'Penang Food Trail',
                  textCapitalization: TextCapitalization.words,
                  validator: (value) => Validators.requiredField(value, 'trip name'),
                ),
                const SizedBox(height: 14),
                CustomTextField(
                  controller: _destinationController,
                  label: 'Destination',
                  hint: 'Penang',
                  textCapitalization: TextCapitalization.words,
                  validator: (value) => Validators.requiredField(value, 'destination'),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(CupertinoIcons.calendar),
                  label: Text(formatDate(_date)),
                ),
                const SizedBox(height: 14),
                Text('Convoy', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                if (mockConvoys.isEmpty)
                  const Text('Create a convoy first.')
                else
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _convoyId,
                    hint: const Text('Choose a convoy'),
                    items: [
                      for (final convoy in mockConvoys)
                        DropdownMenuItem<String>(
                          value: convoy.id,
                          child: Text(convoy.name),
                        ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _convoyId = value;
                        _convoyError = null;
                      });
                    },
                  ),
                if (_convoyError != null)
                  Text(
                    _convoyError!,
                    style: const TextStyle(color: AppColors.error),
                  ),
                const SizedBox(height: 18),
                Text('Optional stops', style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: _stopController,
                        label: 'Stop',
                        hint: 'Ayer Keroh R&R',
                        textCapitalization: TextCapitalization.words,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _addStop,
                      icon: const Icon(CupertinoIcons.plus),
                    ),
                  ],
                ),
                for (var i = 0; i < _stops.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    title: Text(_stops[i]),
                    trailing: IconButton(
                      onPressed: () => setState(() => _stops.removeAt(i)),
                      icon: const Icon(CupertinoIcons.xmark_circle_fill),
                    ),
                  ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Save trip',
                  isLoading: _isLoading,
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
