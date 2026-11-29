import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_application_brt_bub/config/api_config.dart';
import 'package:flutter_application_brt_bub/models/bus_live_location.dart';

/// ดึงพิกัดรถเมล์สด (API + ข้อมูลสำรองเมื่อออฟไลน์)
class BusTrackingService {
  static final BusTrackingService _instance = BusTrackingService._internal();
  factory BusTrackingService() => _instance;
  BusTrackingService._internal();

  Future<List<BusLiveLocation>> getLiveBuses() async {
    try {
      final res = await http
          .get(Uri.parse(ApiConfig.busLiveLocations))
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        return (jsonDecode(res.body) as List)
            .map((b) => BusLiveLocation.fromMap(b as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    final now = DateTime.now();
    return [
      BusLiveLocation(
        busId: 1,
        busCode: 'BRT-01',
        busName: 'BRT Express 01',
        driverName: 'ສົມພອນ (Somphone)',
        latitude: 18.0100,
        longitude: 102.6250,
        speedKmh: 35,
        currentStation: 'ດົງໂດກ (Dongdok)',
        nextStation: 'ຕະຫຼາດເຊົ້າ (Talat Sao)',
        etaMinutes: 8,
        status: 'moving',
        lastUpdated: now,
      ),
      BusLiveLocation(
        busId: 2,
        busCode: 'BRT-02',
        busName: 'BRT Airport Link 02',
        driverName: 'ບຸນມີ (Bounmy)',
        latitude: 17.9750,
        longitude: 102.5900,
        speedKmh: 40,
        currentStation: 'ຕະຫຼາດເຊົ້າ (Talat Sao)',
        nextStation: 'ສະໜາມບິນວັດໄຕ (Wattay Airport)',
        etaMinutes: 12,
        status: 'moving',
        lastUpdated: now,
      ),
    ];
  }

  Stream<List<BusLiveLocation>> streamLiveBuses() async* {
    while (true) {
      yield await getLiveBuses();
      await Future.delayed(const Duration(seconds: 3));
    }
  }
}
