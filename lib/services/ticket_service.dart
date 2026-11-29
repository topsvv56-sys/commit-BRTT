import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_application_brt_bub/models/ticket_model.dart';
import 'dynamic_qr_service.dart';
import 'offline_ticket_cache.dart';

/// จัดการตั๋วโดยสาร (Firebase Firestore + OfflineTicketCache)
class TicketService {
  static final TicketService _instance = TicketService._internal();
  factory TicketService() => _instance;
  TicketService._internal();

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _cache = OfflineTicketCache();

  String get currentUserId => _auth.currentUser?.uid ?? 'guest_user';
  String get currentUserEmail =>
      _auth.currentUser?.email ?? 'passenger@brt.com';

  static String generateTicketId() {
    final now = DateTime.now();
    final ym =
        '${now.year.toString().substring(2)}${now.month.toString().padLeft(2, '0')}';
    return 'BRT-$ym-${1000 + Random().nextInt(9000)}';
  }

  Future<TicketModel> createTicket({
    required String originStation,
    required String destinationStation,
    required int quantity,
    required int totalAmount,
    String paymentMethod = 'BCEL OnePay',
    String? transactionId,
    String status = 'paid',
    String? existingId,
  }) async {
    final now = DateTime.now();
    final ticketId = existingId ?? generateTicketId();
    final expiresAt = now.add(const Duration(hours: 24));

    final ticket = TicketModel(
      id: ticketId,
      userId: currentUserId,
      userEmail: currentUserEmail,
      originStation: originStation,
      destinationStation: destinationStation,
      quantity: quantity,
      pricePerTicket: quantity > 0 ? totalAmount ~/ quantity : totalAmount,
      totalAmount: totalAmount,
      currency: 'LAK',
      status: status,
      paymentMethod: paymentMethod,
      transactionId: transactionId ?? 'TXN-${now.millisecondsSinceEpoch}',
      createdAt: now,
      expiresAt: expiresAt,
      qrPayload: DynamicQrService.generateDynamicPayload(
        ticketId: ticketId,
        origin: originStation,
        destination: destinationStation,
        quantity: quantity,
        expiresAt: expiresAt,
      ),
    );

    await _cache.saveTicket(ticket);
    try {
      await _firestore
          .collection('tickets')
          .doc(ticket.id)
          .set(ticket.toMap())
          .timeout(const Duration(seconds: 2));
    } catch (_) {}

    return ticket;
  }

  Future<List<TicketModel>> getUserTickets() async {
    final List<TicketModel> tickets = [];
    try {
      final snap = await _firestore
          .collection('tickets')
          .where('userId', isEqualTo: currentUserId)
          .orderBy('createdAt', descending: true)
          .get()
          .timeout(const Duration(seconds: 3));
      tickets.addAll(snap.docs.map((d) => TicketModel.fromMap(d.data(), d.id)));
    } catch (_) {}

    for (final cached in await _cache.getCachedTickets()) {
      if (!tickets.any((t) => t.id == cached.id)) tickets.add(cached);
    }
    tickets.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return tickets;
  }

  Future<TicketValidationResult> validateAndUseTicket({
    required String rawQrPayload,
    required String stationId,
    String? staffId,
  }) async {
    final check = DynamicQrService.verifyScannedPayload(rawQrPayload);
    if (!check.isValid || check.ticketId == null) return check;

    final ticketId = check.ticketId!;
    final cached = await _cache.getTicketById(ticketId);
    if (cached != null && cached.status == 'used') {
      return TicketValidationResult(
        isValid: false,
        status: 'ALREADY_USED',
        message: 'ຕົ໋ວໃບນີ້ຖືກໃຊ້ງານແລ້ວ',
        ticketId: ticketId,
      );
    }

    await markTicketAsUsed(ticketId);
    return TicketValidationResult(
      isValid: true,
      status: 'SUCCESS',
      message: 'ຜ່ານປະຕູສຳເລັດ! ຂໍໃຫ້ເດີນທາງໂດຍສະຫວັດດີພາບ',
      ticketId: ticketId,
      origin: check.origin,
      destination: check.destination,
      quantity: check.quantity,
    );
  }

  Future<bool> markTicketAsUsed(String ticketId) =>
      _updateStatus(ticketId, 'used');

  Future<bool> markTicketAsPaid(String ticketId) =>
      _updateStatus(ticketId, 'paid');

  Future<bool> _updateStatus(String ticketId, String status) async {
    final now = DateTime.now();
    try {
      await _firestore
          .collection('tickets')
          .doc(ticketId)
          .update({
            'status': status,
            if (status == 'used') 'usedAt': now.toIso8601String(),
          })
          .timeout(const Duration(seconds: 2));
    } catch (_) {}

    await _cache.updateTicketStatus(ticketId, status, usedAt: now);
    return true;
  }
}
