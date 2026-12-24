/// Abstract offline-first storage contract.
abstract class LocalStorage {
  Future<String?> readState();
  Future<void> writeState(String json);
  Future<void> clear();
}
