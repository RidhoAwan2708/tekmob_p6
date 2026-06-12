import 'package:geolocator/geolocator.dart';

class LocationService {
  String? currentLat;
  String? currentLng;

  Future<bool> getCurrentLocation() async {
    try {
      // 1. Cek apakah GPS service nyala
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Layanan lokasi GPS dimatikan.');
      }

      // 2. Cek Izin
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Izin lokasi ditolak oleh pengguna.');
        }
      }

      // 3. Ambil Lokasi Utama
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 5), // Timeout 5 detik agar tidak stuck
      );

      currentLat = position.latitude.toString();
      currentLng = position.longitude.toString();
      return true;

    } catch (e) {
      // 4. FALLBACK (Penyelamat): Jika timeout/error, ambil lokasi terakhir HP
      try {
        Position? lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) {
          currentLat = lastKnown.latitude.toString();
          currentLng = lastKnown.longitude.toString();
          return true;
        }
      } catch (e2) {
        // Gagal total
      }
      return false;
    }
  }
}