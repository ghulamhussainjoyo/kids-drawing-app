import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:kids_drawing_flutter/core/sync/catalog.sync.service.dart';
import 'package:kids_drawing_flutter/data/local/artwork/artwork.catalog.seeder.dart';
import 'package:kids_drawing_flutter/state/genre/genre.view-model.dart';
import 'package:kids_drawing_flutter/state/setting/setting.view-model.dart';

class SplashViewModel extends ChangeNotifier {
  final CatalogSyncService syncService;
  final ArtworkCatalogSeeder seeder;
  final SettingViewModel settingViewModel;
  final GenreViewModel genreViewModel;
  final String deviceId;

  SplashViewModel({
    required this.syncService,
    required this.seeder,
    required this.settingViewModel,
    required this.genreViewModel,
    required this.deviceId,
  });

  double _progress = 0;
  String _statusMessage = '';
  bool _isFirstLaunch = false;
  bool _isReady = false;
  bool _showOfflineOption = false;

  double get progress => _progress;
  String get statusMessage => _statusMessage;
  bool get isFirstLaunch => _isFirstLaunch;
  bool get isReady => _isReady;
  bool get showOfflineOption => _showOfflineOption;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  Future<void> initialize() async {
    final hasCatalog = await syncService.hasLocalCatalog();
    _isFirstLaunch = !hasCatalog;
    notifyListeners();

    if (hasCatalog) {
      await _returningUserFlow();
    } else {
      await _firstLaunchFlow();
    }
  }

  Future<void> _returningUserFlow() async {
    _setStatus(0.5, 'Loading...');
    final lang = settingViewModel.language;

    await seeder.bakeMissingThumbnails(deviceId);
    genreViewModel.loadGenres(lang);
    _markReady();

    _backgroundSyncIfStale();
  }

  Future<void> _firstLaunchFlow() async {
    _setStatus(0.05, 'Checking connection...');

    final results = await Connectivity().checkConnectivity();
    final online = results.any((r) => r != ConnectivityResult.none);

    if (online) {
      await _syncAndProceed();
    } else {
      _showOfflineOption = true;
      _setStatus(0.05, 'No internet connection');
      _listenForConnection();
    }
  }

  void _listenForConnection() {
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      final online = results.any((r) => r != ConnectivityResult.none);
      if (online && !_isReady) {
        _connectivitySub?.cancel();
        _showOfflineOption = false;
        notifyListeners();
        _syncAndProceed();
      }
    });
  }

  Future<void> _syncAndProceed() async {
    _setStatus(0.1, 'Downloading artworks...');
    final lang = settingViewModel.language;
    final success = await syncService.sync(language: lang);

    if (!success) {
      _setStatus(0.3, 'Setting up offline art...');
      await seeder.seedIfEmpty(deviceId);
    } else {
      _setStatus(0.7, 'Preparing thumbnails...');
    }

    _setStatus(0.75, 'Preparing thumbnails...');
    await seeder.bakeMissingThumbnails(deviceId);

    _setStatus(0.95, 'Almost ready...');
    settingViewModel
      ..reloadLocals()
      ..refreshLanguages();

    genreViewModel.loadGenres(lang);
    _markReady();
  }

  Future<void> playOffline() async {
    _showOfflineOption = false;
    _setStatus(0.2, 'Setting up offline art...');
    await seeder.seedIfEmpty(deviceId);

    _setStatus(0.7, 'Preparing thumbnails...');
    await seeder.bakeMissingThumbnails(deviceId);

    _setStatus(0.95, 'Almost ready...');
    final lang = settingViewModel.language;
    genreViewModel.loadGenres(lang);
    _markReady();
  }

  void _backgroundSyncIfStale() {
    if (!syncService.isSyncStale()) return;
    final lang = settingViewModel.language;
    syncService.sync(language: lang).then((_) async {
      await seeder.bakeMissingThumbnails(deviceId);
      settingViewModel
        ..reloadLocals()
        ..refreshLanguages();
      genreViewModel.loadGenres(lang);
    });
  }

  void _setStatus(double progress, String message) {
    _progress = progress;
    _statusMessage = message;
    notifyListeners();
  }

  void _markReady() {
    _progress = 1.0;
    _isReady = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}
