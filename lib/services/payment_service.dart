import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:flutter_application_brt_bub/config/api_config.dart';
import 'package:flutter_application_brt_bub/models/ticket_model.dart';
import 'ticket_service.dart';

class PaymentResult {
  final bool isSuccess;
  final String transactionId;
  final String message;
  final String? orderRef;
  final TicketModel? ticket;

  PaymentResult({
    required this.isSuccess,
    required this.transactionId,
    required this.message,
    this.orderRef,
    this.ticket,
  });
}

class PaymentOrderInfo {
  final String orderRef;
  final String qrData;
  final int amount;
  final DateTime expiresAt;

  PaymentOrderInfo({
    required this.orderRef,
    required this.qrData,
    required this.amount,
    required this.expiresAt,
  });
}

/// สร้าง Lao QR และตรวจสอบการชำระเงิน
class PaymentService {
  static final PaymentService _instance = PaymentService._internal();
  factory PaymentService() => _instance;
  PaymentService._internal();

  static String generatePaymentQrString({
    required int amount,
    required String orderRef,
    String merchantName = ApiConfig.bcelMerchantName,
  }) {
    return 'LAOQR://PAY?mid=${ApiConfig.bcelMerchantId}&mc=${Uri.encodeComponent(merchantName)}&ref=$orderRef&amt=$amount&cur=LAK';
  }

  Future<PaymentOrderInfo> createPaymentOrder({
    required int totalAmount,
    required String originStation,
    required String destinationStation,
    required int quantity,
  }) async {
    final rand = 1000 + Random().nextInt(9000);
    final orderRef =
        'BRT-ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}-$rand';
    return PaymentOrderInfo(
      orderRef: orderRef,
      qrData: generatePaymentQrString(amount: totalAmount, orderRef: orderRef),
      amount: totalAmount,
      expiresAt: DateTime.now().add(const Duration(minutes: 10)),
    );
  }

  Future<bool> checkPaymentStatusOnServer(String orderRef) async {
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.paymentCheckStatus}/$orderRef'))
          .timeout(const Duration(seconds: 3));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['status'] == 'PAID' || data['isSuccess'] == true;
      }
    } catch (_) {}
    return false;
  }

  Future<PaymentResult> simulateBankWebhookPayment({
    required String originStation,
    required String destinationStation,
    required int quantity,
    required int totalAmount,
    String paymentMethod = 'BCEL OnePay',
  }) async {
    await Future.delayed(const Duration(seconds: 2));
    final txnId = 'BCEL-TXN-${100000 + Random().nextInt(900000)}';
    final ticket = await TicketService().createTicket(
      originStation: originStation,
      destinationStation: destinationStation,
      quantity: quantity,
      totalAmount: totalAmount,
      paymentMethod: paymentMethod,
      transactionId: txnId,
    );
    return PaymentResult(
      isSuccess: true,
      transactionId: txnId,
      message: 'ຊຳລະເງິນສຳເລັດ',
      ticket: ticket,
    );
  }
}
