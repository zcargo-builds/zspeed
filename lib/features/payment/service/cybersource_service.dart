import 'package:injectable/injectable.dart';

/// Result of a CyberSource payment processing request.
class CyberSourceResult {
  final String transactionId;
  final String status;
  final String reasonCode;
  final double amount;
  final String currency;

  const CyberSourceResult({
    required this.transactionId,
    required this.status,
    required this.reasonCode,
    required this.amount,
    required this.currency,
  });

  /// Whether the payment was authorised successfully.
  bool get isSuccess => reasonCode == '100';
}

/// CyberSource payment gateway service.
///
/// Currently returns mock responses for testing the end-to-end payment flow.
/// Replace the [processSalePayment] body with an `http.post()` call to the
/// `processCardPayment` Cloud Function once CyberSource credentials are ready.
@lazySingleton
class CyberSourceService {
  static final CyberSourceService _instance = CyberSourceService._internal();
  factory CyberSourceService() => _instance;
  CyberSourceService._internal();

  /// Process a sale transaction (authorise + capture in one step).
  ///
  /// [orderId] is used as the merchant reference number.
  /// [currency] defaults to 'EGP'.
  ///
  /// **Mock mode:** always returns a successful response after a short delay.
  /// Replace with a real Cloud Function call in production.
  Future<CyberSourceResult> processSalePayment({
    required double amount,
    required String orderId,
    String currency = 'EGP',
  }) async {
    // Simulate network latency
    await Future.delayed(const Duration(milliseconds: 1500));

    // Mock successful authorisation response
    return CyberSourceResult(
      transactionId: 'MOCK-${DateTime.now().millisecondsSinceEpoch}',
      status: 'AUTHORIZED',
      reasonCode: '100',
      amount: amount,
      currency: currency,
    );
  }
}
