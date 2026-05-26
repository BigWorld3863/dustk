import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkStatus {
  const NetworkStatus({Connectivity? connectivity})
    : _connectivity = connectivity;

  final Connectivity? _connectivity;

  Future<bool> get isConnected async {
    final results = await (_connectivity ?? Connectivity()).checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }
}
