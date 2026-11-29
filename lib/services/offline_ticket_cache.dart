import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_brt_bub/models/ticket_model.dart';

/// เก็บข้อมูลตั๋วลงในเครื่องแบบ Offline (สูงสุด 50 ใบล่าสุด)
class OfflineTicketCache {
  static final OfflineTicketCache _instance = OfflineTicketCache._internal();
  factory OfflineTicketCache() => _instance;
  OfflineTicketCache._internal();

  static const _storageKey = 'brt_offline_cached_tickets_v2';

  Future<void> saveTicket(TicketModel ticket) async {
    final all = await getCachedTickets();
    all.removeWhere((t) => t.id == ticket.id);
    all.insert(0, ticket);
    await _saveAll(all.take(50).toList());
  }

  Future<List<TicketModel>> getCachedTickets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return [];
      return (jsonDecode(raw) as List)
          .map((e) => TicketModel.fromMap(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<TicketModel?> getTicketById(String ticketId) async {
    final matches = (await getCachedTickets()).where((t) => t.id == ticketId);
    return matches.isNotEmpty ? matches.first : null;
  }

  Future<void> updateTicketStatus(
    String ticketId,
    String newStatus, {
    DateTime? usedAt,
  }) async {
    final all = await getCachedTickets();
    final i = all.indexWhere((t) => t.id == ticketId);
    if (i < 0) return;
    all[i] = all[i].copyWith(
      status: newStatus,
      usedAt: newStatus == 'used' ? (usedAt ?? DateTime.now()) : all[i].usedAt,
    );
    await _saveAll(all);
  }

  Future<void> _saveAll(List<TicketModel> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(list.map((t) => t.toMap()).toList()),
    );
  }
}
