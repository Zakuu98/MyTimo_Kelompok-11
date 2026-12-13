import '../models/plant_summary.dart';

abstract class PlantRepositoryInterface {
  Future<int> getPlantCount();

  Future<List<PlantSummary>> getPlantSummaries();
}

class MockPlantRepository implements PlantRepositoryInterface {
  final int initialCount;
  final Duration delay;

  const MockPlantRepository({
    this.initialCount = 0,
    this.delay = const Duration(milliseconds: 100),
  });

  @override
  Future<int> getPlantCount() async {
    if (delay > Duration.zero) await Future.delayed(delay);
    return initialCount;
  }

  @override
  Future<List<PlantSummary>> getPlantSummaries() async {
    if (delay > Duration.zero) await Future.delayed(delay);
    if (initialCount == 0) return [];

    final now = DateTime.now();
    final samplePlants = [
      PlantSummary(
        id: 'plant_cherry_a',
        name: 'Tomat Cherry Blok A',
        imagePath: 'assets/images/hero_tomatoes.webp',
        isActive: true,
        scanCount: 0,
        plantedDate: now.subtract(const Duration(days: 63)),
      ),
      PlantSummary(
        id: 'plant_servo_b',
        name: 'Tomat Servo Bedeng 1',
        imagePath: 'assets/images/hero_tomatoes.webp',
        isActive: true,
        scanCount: 1,
        plantedDate: now.subtract(const Duration(days: 45)),
      ),
      PlantSummary(
        id: 'plant_mawar_c',
        name: 'Tomat Mawar Bedeng 4',
        imagePath: null,
        isActive: false,
        scanCount: 3,
        plantedDate: now.subtract(const Duration(days: 14)),
      ),
      PlantSummary(
        id: 'plant_roma_b',
        name: 'Tomat Roma Bedeng 2',
        imagePath: 'assets/images/hero_tomatoes.webp',
        isActive: true,
        scanCount: 3,
        plantedDate: now.subtract(const Duration(days: 55)),
      ),
    ];

    if (initialCount <= samplePlants.length) {
      return samplePlants.sublist(0, initialCount);
    }

    return List.generate(
      initialCount,
      (index) => PlantSummary(
        id: 'plant_${index + 1}',
        name: index == 0 ? 'Tomat Cherry Blok A' : 'Tomat Varietas ${index + 1}',
        imagePath: 'assets/images/hero_tomatoes.webp',
        isActive: true,
        scanCount: 0,
      ),
    );
  }
}
