import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:z_speed/features/order/view/order_tracking_screen.dart';
import 'package:z_speed/features/payment/cubit/cybersource_checkout_cubit.dart';
import 'package:z_speed/features/payment/cubit/cybersource_checkout_state.dart';
import 'package:z_speed/features/payment/datasource/cybersource_payment_datasource.dart';
import 'package:z_speed/features/payment/repository/cybersource_payment_repository.dart';
import 'package:z_speed/features/payment/view/checkout_webview_page.dart';
import 'package:z_speed/features/payment/widgets/stale_cart_diff_sheet.dart';
import 'package:z_speed/features/payment/widgets/attempt_cap_reached_dialog.dart';

class CardPaymentScreen extends StatefulWidget {
  final String orderId;
  final double amount;

  const CardPaymentScreen({
    super.key,
    required this.orderId,
    required this.amount,
  });

  @override
  State<CardPaymentScreen> createState() => _CardPaymentScreenState();
}

class _CardPaymentScreenState extends State<CardPaymentScreen> {
  late final CyberSourcePaymentDatasource _datasource;
  late final CyberSourcePaymentRepository _repository;
  late final CyberSourceCheckoutCubit _cubit;

  @override
  void initState() {
    super.initState();
    _datasource = CyberSourcePaymentDatasource();
    _repository = CyberSourcePaymentRepositoryImpl(_datasource);
    _cubit = CyberSourceCheckoutCubit(_repository);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _startPayment() {
    final screenSize = MediaQuery.of(context).size;
    final devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    final locale =
        Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';

    _cubit.start(
      widget.orderId,
      '',
      (screenSize.height * devicePixelRatio).round(),
      (screenSize.width * devicePixelRatio).round(),
      'Flutter App',
      locale: locale,
    );
  }

  void _openCheckoutWebview(OpeningCheckout state) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CheckoutWebviewPage(
          endpointUrl: state.endpointUrl,
          signedFields: state.signedFields,
          onReturn: (attemptId, uri) {
            Navigator.of(context).pop();
            _cubit.onReturnFromWebview(attemptId);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocConsumer<CyberSourceCheckoutCubit, CyberSourceCheckoutState>(
        listener: (context, state) {
          if (state is OpeningCheckout) {
            _openCheckoutWebview(state);
          } else if (state is Success) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) => OrderTrackingScreen(orderId: widget.orderId),
              ),
            );
          } else if (state is StaleCart) {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => StaleCartDiffSheet(diff: state.diff),
            );
          } else if (state is AttemptCapReached) {
            showDialog(
              context: context,
              builder: (_) =>
                  AttemptCapReachedDialog(cooldownUntil: state.cooldownUntil),
            );
          } else if (state is BillingIncomplete) {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Complete your billing profile'),
                content: Text(
                    'Please complete these fields before paying: ${state.missingFields.join(", ")}'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
          } else if (state is Failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(_getFailureMessage(state.reason)),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          return _buildContent(state);
        },
      ),
    );
  }

  Widget _buildContent(CyberSourceCheckoutState state) {
    const orange = Color(0xFFF35535);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F1117) : theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Card Payment',
          style: TextStyle(
            color: isDark ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: isDark ? const Color(0xFF181B26) : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.black87,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
            height: 1,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF181B26) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF2A2F40) : Colors.grey.shade200,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.3)
                        : Colors.black.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order Summary',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF2D3748),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Order #${widget.orderId.substring(0, 8).toUpperCase()}',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? const Color(0xFF94A3B8) : Colors.grey[600],
                        ),
                      ),
                      Text(
                        'EGP ${widget.amount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: orange,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 16,
                  color: isDark ? const Color(0xFF64748B) : Colors.grey[500],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your payment is secured and processed via CyberSource',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? const Color(0xFF64748B) : Colors.grey[500],
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            _buildStateWidget(state, orange),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildStateWidget(CyberSourceCheckoutState state, Color orange) {
    if (state is Validating ||
        state is AwaitingConfirmation ||
        state is Polling) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: orange.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.5,
              ),
            ),
            SizedBox(width: 16),
            Text(
              'Processing...',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _startPayment,
        style: ElevatedButton.styleFrom(
          backgroundColor: orange,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          'Pay EGP ${widget.amount.toStringAsFixed(2)}',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  String _getFailureMessage(String reason) {
    switch (reason) {
      case 'role_forbidden':
        return 'Card payments are only available for customers.';
      case 'billing_profile_incomplete':
        return 'Please complete your billing profile before paying.';
      case 'cart_changed':
        return 'Your cart has changed. Please review and try again.';
      case 'attempt_cap_reached':
        return 'Maximum payment attempts reached. Please try later.';
      case 'polling_timeout':
        return 'Payment confirmation timed out. Please check order status.';
      default:
        return 'Payment failed: $reason';
    }
  }
}
