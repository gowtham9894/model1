import 'package:flutter/foundation.dart';

import '../data/repositories/app_repository.dart';
import '../data/storage/local_storage.dart';

/// Central reactive state controller for Home Management.
class AppController extends ChangeNotifier {
  AppController({
    AppRepository? repository,
  }) : repository = repository ??
            LocalAppRepository(storage: SharedPreferencesStorage());

  final AppRepository repository;
  AppState? state;
  Object? error;
  bool isLoading = false;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      state = await repository.load();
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
