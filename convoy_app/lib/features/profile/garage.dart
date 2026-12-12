import 'package:convoy_app/core/api/api.dart';

class UserCar {
  UserCar({
    required this.id,
    required this.brand,
    required this.model,
    required this.variant,
    required this.year,
    required this.engineCc,
    required this.hp,
    required this.nm,
    this.photoPath,
  });

  final String id;
  final String brand;
  final String model;
  final String variant;
  final int year;
  final int engineCc;
  final int hp;
  final int nm;
  final String? photoPath;

  String get title => '$brand $model';

  String get specs => '$year  ·  $engineCc cc  ·  $hp HP  ·  $nm NM';
}

final List<UserCar> dataCars = [];

UserCar _carFrom(Map<String, dynamic> json) {
  return UserCar(
    id: json['id'] as String,
    brand: json['brand'] as String,
    model: json['model'] as String,
    variant: json['variant'] as String,
    year: json['year'] as int,
    engineCc: json['engineCc'] as int,
    hp: json['hp'] as int,
    nm: json['nm'] as int,
    photoPath: json['photoPath'] as String?,
  );
}

Future<void> reloadCars() async {
  final data = await Api.get('/api/cars');
  final cars = (data['cars'] as List)
      .map((item) => _carFrom(item as Map<String, dynamic>))
      .toList();
  dataCars
    ..clear()
    ..addAll(cars);
}

Future<String?> addCar({
  required String brand,
  required String model,
  required String variant,
  required int year,
  required int engineCc,
  required int hp,
  required int nm,
  String? photoPath,
}) async {
  try {
    await Api.post('/api/cars', {
      'brand': brand,
      'model': model,
      'variant': variant,
      'year': year,
      'engineCc': engineCc,
      'horsepower': hp,
      'torqueNm': nm,
      'photoUrl': photoPath ?? '',
    });
    await reloadCars();
    return null;
  } on ApiException catch (error) {
    return error.message;
  }
}

bool carAlreadyAdded(String brand, String model, String variant) {
  String key(String value) => value.trim().toLowerCase();
  final brandKey = key(brand);
  final modelKey = key(model);
  final variantKey = key(variant);
  for (final car in dataCars) {
    if (key(car.brand) == brandKey &&
        key(car.model) == modelKey &&
        key(car.variant) == variantKey) {
      return true;
    }
  }
  return false;
}

UserCar? findCarById(String id) {
  for (final car in dataCars) {
    if (car.id == id) {
      return car;
    }
  }
  return null;
}

Future<String?> deleteCar(String id) async {
  try {
    await Api.delete('/api/cars/$id');
    await reloadCars();
    return null;
  } on ApiException catch (error) {
    return error.message;
  }
}
