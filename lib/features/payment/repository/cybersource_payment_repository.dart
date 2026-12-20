import 'package:z_speed/features/payment/datasource/cybersource_payment_datasource.dart';

abstract class CyberSourcePaymentRepository {
  Future<CheckoutSessionResult> createCheckoutSession({
    required String orderId,
    required String ipAddress,
    required int viewportHeight,
    required int viewportWidth,
    required String userAgent,
    String locale = "en",
  });

  Future<PaymentStatusResult> getPaymentStatus({
    required String orderId,
    required String attemptId,
  });
}

class CyberSourcePaymentRepositoryImpl implements CyberSourcePaymentRepository {
  final CyberSourcePaymentDatasource _datasource;

  CyberSourcePaymentRepositoryImpl(this._datasource);

  @override
  Future<CheckoutSessionResult> createCheckoutSession({
    required String orderId,
    required String ipAddress,
    required int viewportHeight,
    required int viewportWidth,
    required String userAgent,
    String locale = "en",
  }) {
    return _datasource.createCheckoutSession(
      orderId: orderId,
      ipAddress: ipAddress,
      viewportHeight: viewportHeight,
      viewportWidth: viewportWidth,
      userAgent: userAgent,
      locale: locale,
    );
  }

  @override
  Future<PaymentStatusResult> getPaymentStatus({
    required String orderId,
    required String attemptId,
  }) {
    return _datasource.getPaymentStatus(
      orderId: orderId,
      attemptId: attemptId,
    );
  }
}