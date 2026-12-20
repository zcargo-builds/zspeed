import 'package:equatable/equatable.dart';

class StaleCartDiffItem extends Equatable {
  final String itemId;
  final String reason;
  final String oldValue;
  final String newValue;

  const StaleCartDiffItem({
    required this.itemId,
    required this.reason,
    required this.oldValue,
    required this.newValue,
  });

  @override
  List<Object?> get props => [itemId, reason, oldValue, newValue];
}

abstract class CyberSourceCheckoutState extends Equatable {
  const CyberSourceCheckoutState();
}

class Initial extends CyberSourceCheckoutState {
  const Initial();

  @override
  List<Object?> get props => [];
}

class Validating extends CyberSourceCheckoutState {
  const Validating();

  @override
  List<Object?> get props => [];
}

class OpeningCheckout extends CyberSourceCheckoutState {
  final String attemptId;
  final String endpointUrl;
  final Map<String, String> signedFields;

  const OpeningCheckout({
    required this.attemptId,
    required this.endpointUrl,
    required this.signedFields,
  });

  @override
  List<Object?> get props => [attemptId, endpointUrl, signedFields];
}

class AwaitingConfirmation extends CyberSourceCheckoutState {
  final String attemptId;
  const AwaitingConfirmation(this.attemptId);

  @override
  List<Object?> get props => [attemptId];
}

class Polling extends CyberSourceCheckoutState {
  final String attemptId;
  const Polling(this.attemptId);

  @override
  List<Object?> get props => [attemptId];
}

class Success extends CyberSourceCheckoutState {
  final String orderId;
  final int amount;
  final String currency;

  const Success({
    required this.orderId,
    required this.amount,
    required this.currency,
  });

  @override
  List<Object?> get props => [orderId, amount, currency];
}

class Failure extends CyberSourceCheckoutState {
  final String reason;
  const Failure(this.reason);

  @override
  List<Object?> get props => [reason];
}

class StaleCart extends CyberSourceCheckoutState {
  final List<StaleCartDiffItem> diff;
  const StaleCart(this.diff);

  @override
  List<Object?> get props => [diff];
}

class AttemptCapReached extends CyberSourceCheckoutState {
  final DateTime cooldownUntil;
  const AttemptCapReached(this.cooldownUntil);

  @override
  List<Object?> get props => [cooldownUntil];
}

class BillingIncomplete extends CyberSourceCheckoutState {
  final List<String> missingFields;
  const BillingIncomplete(this.missingFields);

  @override
  List<Object?> get props => [missingFields];
}