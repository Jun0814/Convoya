import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:convoy_app/core/theme/app_colors.dart';
import 'package:convoy_app/core/theme/app_spacing.dart';
import 'package:convoy_app/core/utils/navigation.dart';
import 'package:convoy_app/core/widgets/app_card.dart';
import 'package:convoy_app/core/widgets/live_refresh.dart';
import 'package:convoy_app/core/widgets/confirm_dialog.dart';
import 'package:convoy_app/core/widgets/empty_state.dart';
import 'package:convoy_app/core/widgets/local_photo.dart';
import 'package:convoy_app/features/profile/garage.dart';

class CarsScreen extends StatefulWidget {
  const CarsScreen({super.key});

  @override
  State<CarsScreen> createState() => _CarsScreenState();
}

class _CarsScreenState extends State<CarsScreen> with LiveRefresh {
  @override
  void initState() {
    super.initState();
    watchServer(reloadCars);
  }

  Future<void> _add() {
    return pushAndRefresh(
      context: context,
      route: '/cars/add',
      onReturn: () => setState(() {}),
    );
  }

  Future<void> _delete(UserCar car) async {
    final shouldDelete = await showConfirmDialog(
      context: context,
      title: 'Remove this car?',
      message: '${car.title} will leave your garage.',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!shouldDelete || !mounted) {
      return;
    }
    final message = await deleteCar(car.id);
    if (!mounted) {
      return;
    }
    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My cars'),
        actions: [
          IconButton(onPressed: _add, icon: const Icon(CupertinoIcons.plus)),
        ],
      ),
      body: dataCars.isEmpty
          ? EmptyState(
              icon: CupertinoIcons.car_detailed,
              title: 'No cars yet',
              message: 'Add the car you drive so events can show it.',
              buttonLabel: 'Add a car',
              onButtonPressed: _add,
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                8,
                AppSpacing.page,
                24,
              ),
              itemCount: dataCars.length,
              itemBuilder: (context, index) {
                final car = dataCars[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Row(
                      children: [
                        _CarPhoto(path: car.photoPath),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                car.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                car.variant,
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                car.specs,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => _delete(car),
                          icon: const Icon(CupertinoIcons.trash),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _CarPhoto extends StatelessWidget {
  const _CarPhoto({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: LocalPhoto(
        path: path,
        fallback: const Icon(CupertinoIcons.car_detailed),
      ),
    );
  }
}
