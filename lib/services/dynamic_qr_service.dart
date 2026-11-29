import 'dart:convert';

class TicketValidationResult {
  final bool isValid;
  final String status;
  final String message;
  final String? ticketId;
  final String? origin;
  final String? destination;
  final int quantity;
  final DateTime? expiresAt;

  TicketValidationResult({
    required this.isValid,
    required this.status,
    required this.message,
    this.ticketId,
    this.origin,
    this.destination,
    this.quantity = 1,
    this.expiresAt,
  });
}

/// สร้างและตรวจสอบ QR Code ตั๋ว BRT
class DynamicQrService {
  static const int refreshIntervalSeconds = 30;

  static String generateDynamicPayload({
    required String ticketId,
    required String origin,
    required String destination,
    required int quantity,
    required DateTime expiresAt,
    DateTime? currentTime,
  }) {
    return jsonEncode({
      'app': 'BRT_LAOS',
      'tid': ticketId,
      'from': origin,
      'to': destination,
      'qty': quantity,
      'exp': expiresAt.millisecondsSinceEpoch,
    });
  }

  static TicketValidationResult verifyScannedPayload(String rawPayload) {
    try {
      final data = jsonDecode(rawPayload) as Map<String, dynamic>;
      if (data['app'] != 'BRT_LAOS' || data['tid'] == null) {
        return TicketValidationResult(
          isValid: false,
          status: 'INVALID_FORMAT',
          message: 'QR Code ນີ້ບໍ່ແມ່ນຕົ໋ວຂອງລະບົບ BRT Laos',
        );
      }

      final expMillis = (data['exp'] as num?)?.toInt();
      final expiresAt = expMillis != null
          ? DateTime.fromMillisecondsSinceEpoch(expMillis)
          : null;

      if (expiresAt != null && DateTime.now().isAfter(expiresAt)) {
        return TicketValidationResult(
          isValid: false,
          status: 'EXPIRED',
          message: 'ຕົ໋ວໃບນີ້ໝົດອາຍຸການໃຊ້ງານແລ້ວ',
          ticketId: data['tid'].toString(),
          expiresAt: expiresAt,
        );
      }

      return TicketValidationResult(
        isValid: true,
        status: 'SUCCESS',
        message: 'ຕົ໋ວຖືກຕ້ອງ ພ້ອມໃຊ້ງານ',
        ticketId: data['tid'].toString(),
        origin: data['from']?.toString() ?? '-',
        destination: data['to']?.toString() ?? '-',
        quantity: (data['qty'] as num?)?.toInt() ?? 1,
        expiresAt: expiresAt,
      );
    } catch (_) {
      return TicketValidationResult(
        isValid: false,
        status: 'INVALID_FORMAT',
        message: 'ຮູບແບບ QR Code ບໍ່ຖືກຕ້ອງ',
      );
    }
  }
}
