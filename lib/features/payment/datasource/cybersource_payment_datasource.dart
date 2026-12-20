import 'package:cloud_functions/cloud_functions.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:z_speed/features/payment/model/checkout_session.dart';

class CheckoutSessionResult {
  final String attemptId;
  final CheckoutSession checkoutSession;

  const CheckoutSessionResult({
    required this.attemptId,
    required this.checkoutSession,
  });
}

class PaymentStatusResult {
  final String status;
  final String? orderId;
  final String? attemptId;
  final int? amount;
  final String? currency;
  final String? maskedCardBrand;
  final String? maskedCardLast4;
  final int? pollAfterMs;
  final String? reasonCode;

  const PaymentStatusResult({
    required this.status,
    this.orderId,
    this.attemptId,
    this.amount,
    this.currency,
    this.maskedCardBrand,
    this.maskedCardLast4,
    this.pollAfterMs,
    this.reasonCode,
  });
}

class StaleCartFailure {
  final List<CartDiffItem> diff;
  const StaleCartFailure(this.diff);
}

class CartDiffItem {
  final String itemId;
  final String reason;
  final String oldValue;
  final String newValue;
  const CartDiffItem({
    required this.itemId,
    required this.reason,
    required this.oldValue,
    required this.newValue,
  });
}

class AttemptCapFailure {
  final DateTime cooldownUntil;
  const AttemptCapFailure(this.cooldownUntil);
}

class BillingProfileIncompleteFailure {
  final List<String> missingFields;
  const BillingProfileIncompleteFailure(this.missingFields);
}

class RoleForbiddenFailure {
  const RoleForbiddenFailure();
}

class GenericPaymentFailure {
  final String message;
  const GenericPaymentFailure(this.message);
}

class CyberSourcePaymentDatasource {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  Future<CheckoutSessionResult> createCheckoutSession({
    required String orderId,
    required String ipAddress,
    required int viewportHeight,
    required int viewportWidth,
    required String userAgent,
    String locale = "en",
  }) async {
    try {
      final result = await _functions.httpsCallable('createCheckoutSession').call(<String, dynamic>{
        'orderId': orderId,
        'locale': locale,
        'deviceContext': {
          'ipAddress': ipAddress,
          'viewportHeight': viewportHeight,
          'viewportWidth': viewportWidth,
          'userAgent': userAgent,
        },
      });

      final data = result.data as Map<String, dynamic>;
      return CheckoutSessionResult(
        attemptId: data['attemptId'] as String,
        checkoutSession: CheckoutSession.fromJson(data['checkoutSession'] as Map<String, dynamic>),
      );
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'failed-precondition') {
        final details = e.details as Map<String, dynamic>?;
        if (details != null) {
          if (details['missingFields'] != null) {
            throw BillingProfileIncompleteFailure(
              List<String>.from(details['missingFields'] as List),
            );
          }
          if (details['diff'] != null) {
            throw StaleCartFailure(
              (details['diff'] as List).map((d) => CartDiffItem(
                itemId: d['itemId'] as String,
                reason: d['reason'] as String,
                oldValue: d['oldValue'] as String,
                newValue: d['newValue'] as String,
              )).toList(),
            );
          }
        }
        if (e.message?.contains('cooldown') == true || e.message == 'order_locked_for_cooldown') {
          final orderDoc = await FirebaseFirestore.instance
              .collection('orders')
              .doc(orderId)
              .get();
          final cooldownUntil = (orderDoc.data()?['cooldownUntil'] as Timestamp?)?.toDate();
          throw AttemptCapFailure(cooldownUntil ?? DateTime.now().add(const Duration(minutes: 30)));
        }
      }
      if (e.code == 'permission-denied') {
        throw const RoleForbiddenFailure();
      }
      throw GenericPaymentFailure(e.message ?? 'Unknown error');
    }
  }

  Future<PaymentStatusResult> getPaymentStatus({
    required String orderId,
    required String attemptId,
  }) async {
    try {
      final result = await _functions.httpsCallable('getPaymentStatus').call(<String, dynamic>{
        'orderId': orderId,
        'attemptId': attemptId,
      });

      final data = result.data as Map<String, dynamic>;
      return PaymentStatusResult(
        status: data['status'] as String,
        orderId: orderId,
        attemptId: attemptId,
        amount: data['attempt']?['amount'] as int?,
        currency: data['attempt']?['currency'] as String?,
        maskedCardBrand: data['attempt']?['maskedCardBrand'] as String?,
        maskedCardLast4: data['attempt']?['maskedCardLast4'] as String?,
        pollAfterMs: data['pollAfterMs'] as int?,
        reasonCode: data['attempt']?['reasonCode'] as String?,
      );
    } on FirebaseFunctionsException catch (e) {
      throw GenericPaymentFailure(e.message ?? 'Unknown error');
    }
  }
}