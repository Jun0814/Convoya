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

// MOCK DATA ONLY — Replace with backend integration in a later phase.
final List<UserCar> mockCars = [
  UserCar(
    id: 'car-accord',
    brand: 'Honda',
    model: 'Accord',
    variant: 'CP2 2.4L',
    year: 2014,
    engineCc: 2400,
    hp: 177,
    nm: 223,
  ),
];

UserCar? findCarById(String id) {
  for (final car in mockCars) {
    if (car.id == id) {
      return car;
    }
  }
  return null;
}

void deleteCar(String id) {
  mockCars.removeWhere((car) => car.id == id);
}
