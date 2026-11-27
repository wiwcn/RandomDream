import '../../services/platform/random_dream_platform.dart';
import '../models/generation_record.dart';

/// Persists generation history. In demo mode the history lives in memory only
/// and disappears when the process exits — which is exactly what a privacy
/// focused demo should do.
class HistoryRepository {
  HistoryRepository(this._platform);

  final RandomDreamPlatform _platform;
  static const _historyKey = 'generation_history_v1';
  static const int maxRecords = 100;

  List<GenerationRecord> _records = <GenerationRecord>[];

  List<GenerationRecord> get records => List.unmodifiable(_records);

  Future<List<GenerationRecord>> load() async {
    final raw = await _platform.readSetting(_historyKey);
    if (raw is List) {
      _records = raw
          .whereType<Map>()
          .map((m) => GenerationRecord.fromJson(m))
          .toList(growable: true);
    }
    return records;
  }

  Future<void> add(GenerationRecord record) async {
    _records.insert(0, record);
    if (_records.length > maxRecords) {
      _records = _records.sublist(0, maxRecords);
    }
    await _persist();
  }

  Future<void> markApplied(String id) async {
    final index = _records.indexWhere((r) => r.id == id);
    if (index < 0) return;
    _records[index] = _records[index].copyWith(appliedAsWallpaper: true);
    await _persist();
  }

  Future<void> clear() async {
    _records = <GenerationRecord>[];
    await _persist();
  }

  Future<void> _persist() async {
    await _platform.writeSetting(
      _historyKey,
      _records.map((r) => r.toJson()).toList(),
    );
  }
}
