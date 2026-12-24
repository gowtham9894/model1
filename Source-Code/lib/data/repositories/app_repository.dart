import '../models/appliance.dart';
import '../models/billing_settings.dart';
import '../models/meter_reading.dart';
import '../models/tariff_slab.dart';
import '../storage/local_storage.dart';
import '../storage/seed_data.dart';

abstract class AppRepository {
  Future<AppState> load();
  Future<void> save(AppState state);
  Future<void> clear();
}

class LocalAppRepository implements AppRepository {
  LocalAppRepository({required this.storage});

  final LocalStorage storage;

  @override
  Future<void> clear() => storage.clear();

  @override
  Future<AppState> load() async {
    final source = await storage.readState();
    if (source != null && source.isNotEmpty) {
      return AppState.fromJson(source);
    }

    return AppState(
      appliances: const <Appliance>[],
      meterReadings: const <MeterReading>[],
      slabs: SeedData.defaultSlabs(),
      settings: const BillingSettings(),
    );
  }

  @override
  Future<void> save(AppState state) => storage.writeState(state.toJson());
}

abstract class TariffRepository {
  Future<List<TariffSlab>> loadSlabs();
  Future<void> saveSlabs(List<TariffSlab> slabs);
}
