import 'package:connectivity_plus/connectivity_plus.dart';

/// Réplica de NetworkUtils.kt sobre connectivity_plus.
class NetworkUtils {
  static Future<bool> isOnline() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }

  static Future<bool> isWifiConnected() async {
    final results = await Connectivity().checkConnectivity();
    return results.contains(ConnectivityResult.wifi);
  }
}
