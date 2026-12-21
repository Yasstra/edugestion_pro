import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  ConnectivityService._();

  static final instance = ConnectivityService._();
  final _connectivity = Connectivity();

  Stream<bool> get onlineChanges async* {
    yield await _isOnline();
    await for (final _ in _connectivity.onConnectivityChanged) {
      yield await _isOnline();
    }
  }

  Future<bool> _isOnline() async {
    final results = await _connectivity.checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }
}
