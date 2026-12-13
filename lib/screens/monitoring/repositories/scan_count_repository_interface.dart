abstract class ScanCountRepositoryInterface {
  Future<int> getScanCount(String plantId);
}

class MockScanCountRepository implements ScanCountRepositoryInterface {
  final int defaultScanCount;
  final Map<String, int>? sampleScanCounts;
  final Duration delay;

  const MockScanCountRepository({
    this.defaultScanCount = 0,
    this.sampleScanCounts,
    this.delay = const Duration(milliseconds: 100),
  });

  @override
  Future<int> getScanCount(String plantId) async {
    if (delay > Duration.zero) await Future.delayed(delay);

    if (sampleScanCounts != null && sampleScanCounts!.containsKey(plantId)) {
      return sampleScanCounts![plantId]!;
    }

    return defaultScanCount;
  }
}
