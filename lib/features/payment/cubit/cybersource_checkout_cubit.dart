import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:z_speed/features/payment/cubit/cybersource_checkout_state.dart';
import 'package:z_speed/features/payment/datasource/cybersource_payment_datasource.dart';
import 'package:z_speed/features/payment/repository/cybersource_payment_repository.dart';

class CyberSourceCheckoutCubit extends Cubit<CyberSourceCheckoutState> {
  final CyberSourcePaymentRepository _repository;
  Timer? _pollTimer;
  static const _maxPollDuration = Duration(seconds: 30);
  static const _pollInterval = Duration(seconds: 3);
  String? _orderId;

  CyberSourceCheckoutCubit(this._repository) : super(const Initial());

  Future<void> start(String orderId, String ipAddress, int viewportHeight, int viewportWidth, String userAgent, {String locale = "en"}) async {
    _orderId = orderId;
    emit(const Validating());

    try {
      final result = await _repository.createCheckoutSession(
        orderId: orderId,
        ipAddress: ipAddress,
        viewportHeight: viewportHeight,
        viewportWidth: viewportWidth,
        userAgent: userAgent,
        locale: locale,
      );

      emit(OpeningCheckout(
        attemptId: result.attemptId,
        endpointUrl: result.checkoutSession.endpointUrl,
        signedFields: result.checkoutSession.signedFields,
      ));
    } on StaleCartFailure catch (e) {
      emit(StaleCart(e.diff.map((d) => StaleCartDiffItem(
        itemId: d.itemId,
        reason: d.reason,
        oldValue: d.oldValue,
        newValue: d.newValue,
      )).toList()));
    } on AttemptCapFailure catch (e) {
      emit(AttemptCapReached(e.cooldownUntil));
    } on BillingProfileIncompleteFailure catch (e) {
      emit(BillingIncomplete(e.missingFields));
    } on RoleForbiddenFailure {
      emit(const Failure('role_forbidden'));
    } on GenericPaymentFailure catch (e) {
      emit(Failure(e.message));
    } catch (e) {
      emit(Failure(e.toString()));
    }
  }

  void onReturnFromWebview(String attemptId) {
    emit(AwaitingConfirmation(attemptId));
    _startPolling(attemptId);
  }

  void _startPolling(String attemptId) {
    _pollTimer?.cancel();
    final startTime = DateTime.now();

    _pollTimer = Timer.periodic(_pollInterval, (timer) async {
      if (DateTime.now().difference(startTime) > _maxPollDuration) {
        timer.cancel();
        emit(const Failure('polling_timeout'));
        return;
      }

      try {
        final result = await _repository.getPaymentStatus(
          orderId: _orderId!,
          attemptId: attemptId,
        );

        if (result.status == 'succeeded') {
          timer.cancel();
          emit(Success(
            orderId: result.orderId ?? '',
            amount: result.amount ?? 0,
            currency: result.currency ?? 'EGP',
          ));
        } else if (result.status == 'declined' || result.status == 'failed') {
          timer.cancel();
          emit(Failure(result.reasonCode ?? 'payment_failed'));
        } else if (result.pollAfterMs != null) {
          emit(Polling(attemptId));
        }
      } catch (e) {
        // Continue polling
      }
    });
  }

  Future<void> poll(String orderId, String attemptId, {int retryCount = 0}) async {
    emit(Polling(attemptId));

    if (retryCount >= 10) {
      emit(const Failure('polling_timeout'));
      return;
    }

    try {
      final result = await _repository.getPaymentStatus(
        orderId: orderId,
        attemptId: attemptId,
      );

      switch (result.status) {
        case 'succeeded':
          emit(Success(
            orderId: orderId,
            amount: result.amount ?? 0,
            currency: result.currency ?? 'EGP',
          ));
          break;
        case 'declined':
        case 'failed':
        case 'cancelled':
        case 'expired':
          emit(Failure(result.reasonCode ?? result.status));
          break;
        case 'pending_gateway':
          final delayMs = result.pollAfterMs ?? 3000;
          await Future.delayed(Duration(milliseconds: delayMs));
          await poll(orderId, attemptId, retryCount: retryCount + 1);
          break;
      }
    } on GenericPaymentFailure catch (e) {
      emit(Failure(e.message));
    } catch (e) {
      emit(Failure(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _pollTimer?.cancel();
    return super.close();
  }
}