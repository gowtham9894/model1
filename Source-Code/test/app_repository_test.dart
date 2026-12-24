import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/data/repositories/app_repository.dart';
import 'package:home_management/data/storage/local_storage.dart';

void main() {
  test('local repository seeds default state and persists updates', () async {
    final storage = InMemoryStorage();
    final repository = LocalAppRepository(storage: storage);

    final initial = await repository.load();
    expect(initial.appliances, isEmpty);
    expect(initial.slabs, isNotEmpty);

    await repository.save(initial);
    expect(storage.writeCount, 1);

    final persisted = await repository.load();
    expect(persisted.slabs.length, initial.slabs.length);
  });
}
