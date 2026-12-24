import 'package:flutter/foundation.dart';

import '../data/repositories/app_repository.dart';
import '../data/storage/local_storage.dart';
import '../data/database/powerplan_database.dart';

/// Central reactive state controller for Home Management.
class AppController extends ChangeNotifier {
  AppController({
    AppRepository? repository,
    PowerPlanDatabase? database,
  }) : repository = repository ??
            LocalAppRepository(storage: SharedPreferencesStorage()),
        database = database ?? PowerPlanDatabase();

  final AppRepository repository;
  final PowerPlanDatabase database;
  AppState? state;
  Object? error;
  bool isLoading = false;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      state = await repository.load();
      await database.initializeSampleData();
    } catch (exception) {
      error = exception;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> save(AppState nextState) async {
    try {
      await repository.save(nextState);
      state = nextState;
      error = null;
    } catch (exception) {
      error = exception;
    }
    notifyListeners();
  }
}
