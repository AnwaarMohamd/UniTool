// lib/features/checkout/presentation/screens/stripe_checkout_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/helpers/error_dialog.dart';
import '../../../home/data/models/home_tool_model.dart';
import '../../../share_hub/domain/entities/share_hub_offer.dart';
import '../../data/models/rental_request_model.dart';
import '../../data/repos/checkout_repository.dart';

class StripeCheckoutScreen extends StatefulWidget {
  const StripeCheckoutScreen({
    super.key,
    this.isPurchase = false,
    required this.tool,
    required this.totalDue,
    this.rentalRequest,
    this.shareHubOffer,
  });

  final bool isPurchase;
  final ToolModel tool;
  final double totalDue;
  final RentalRequestModel? rentalRequest;
  final ShareHubOffer? shareHubOffer;

  @override
  State<StripeCheckoutScreen> createState() => _StripeCheckoutScreenState();
}

class _StripeCheckoutScreenState extends State<StripeCheckoutScreen> {
  static const _savedPaymentPrefix = 'saved_payment_info_';

  final _formKey = GlobalKey<FormState>();
  final _cardController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvcController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _repository = CheckoutRepository();
  bool _saveInfo = true;
  bool _isPaying = false;

  @override
  void initState() {
    super.initState();
    _loadSavedPaymentInfo();
  }

  @override
  void dispose() {
    _cardController.dispose();
    _expiryController.dispose();
    _cvcController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isPaying = true);
    try {
      final email = Supabase.instance.client.auth.currentUser?.email ?? '';
      if (_saveInfo) {
        await _savePaymentInfo();
      } else {
        await _clearSavedPaymentInfo();
      }

      // Check if this is a marketplace purchase, ShareHub purchase, or rental
      if (widget.isPurchase) {
        // Marketplace sale flow: sales are stored in rentals with transaction_type = sale.
        final now = DateTime.now();
        final result = await _repository.processRentalPayment(
          rentalRequest: RentalRequestModel(
            toolId: widget.tool.id,
            startDate: now,
            endDate: now,
            totalAmount: widget.totalDue,
            securityDeposit: 0,
          ),
          tool: widget.tool,
          userEmail: email,
          transactionType: 'sale',
        );
        if (!mounted) return;
        Navigator.pop(context, result);
      } else if (widget.shareHubOffer != null) {
        // ShareHub purchase flow
        final result = await _repository.processShareHubPayment(
          needId: widget.shareHubOffer!.needId,
          offerId: widget.shareHubOffer!.id,
          buyerEmail: email,
          sellerId: widget.shareHubOffer!.userId,
          amount: widget.totalDue,
          offerType: widget.shareHubOffer!.offerType,
        );
        if (!mounted) return;
        Navigator.pop(context, result);
      } else {
        // Rental flow
        final result = await _repository.processRentalPayment(
          rentalRequest: widget.rentalRequest!,
          tool: widget.tool,
          userEmail: email,
        );
        if (!mounted) return;
        Navigator.pop(context, result);
      }
    } catch (e) {
      if (!mounted) return;
      showErrorDialog(
        context,
        title: 'Payment Could Not Finish',
        message: _friendlyCheckoutError(e),
        buttonText: 'Review Details',
      );
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  Future<void> _loadSavedPaymentInfo() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    final prefs = await SharedPreferences.getInstance();
    final prefix = '$_savedPaymentPrefix$userId';
    if (!mounted) return;

    setState(() {
      _cardController.text = prefs.getString('${prefix}_card') ?? '';
      _expiryController.text = prefs.getString('${prefix}_expiry') ?? '';
      _cvcController.text = prefs.getString('${prefix}_cvc') ?? '';
      _nameController.text = prefs.getString('${prefix}_name') ?? '';
      _phoneController.text = prefs.getString('${prefix}_phone') ?? '';
      _saveInfo = prefs.getBool('${prefix}_enabled') ?? true;
    });
  }

  Future<void> _savePaymentInfo() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    final prefs = await SharedPreferences.getInstance();
    final prefix = '$_savedPaymentPrefix$userId';
    await Future.wait([
      prefs.setBool('${prefix}_enabled', true),
      prefs.setString('${prefix}_card', _cardController.text.trim()),
      prefs.setString('${prefix}_expiry', _expiryController.text.trim()),
      prefs.setString('${prefix}_cvc', _cvcController.text.trim()),
      prefs.setString('${prefix}_name', _nameController.text.trim()),
      prefs.setString('${prefix}_phone', _phoneController.text.trim()),
    ]);
  }

  Future<void> _clearSavedPaymentInfo() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;

    final prefs = await SharedPreferences.getInstance();
    final prefix = '$_savedPaymentPrefix$userId';
    await Future.wait([
      prefs.setBool('${prefix}_enabled', false),
      prefs.remove('${prefix}_card'),
      prefs.remove('${prefix}_expiry'),
      prefs.remove('${prefix}_cvc'),
      prefs.remove('${prefix}_name'),
      prefs.remove('${prefix}_phone'),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F9FC),
        elevation: 0,
        foregroundColor: Colors.black87,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: Color(0xFFF2F4F7),
                shape: BoxShape.circle,
              ),
              child: const Icon(Remix.store_2_line, size: 18),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'ITI Final sandbox',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF0B2A46),
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Text(
                'Sandbox',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 760;
            final summary = _OrderSummary(
              tool: widget.tool,
              request: widget.rentalRequest,
              totalDue: widget.totalDue,
            );
            final form = _PaymentForm(
              formKey: _formKey,
              email: email,
              cardController: _cardController,
              expiryController: _expiryController,
              cvcController: _cvcController,
              nameController: _nameController,
              phoneController: _phoneController,
              saveInfo: _saveInfo,
              isPaying: _isPaying,
              onSaveInfoChanged: (value) =>
                  setState(() => _saveInfo = value ?? true),
              onPay: _pay,
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: summary),
                  Container(width: 1, color: const Color(0xFFE8EDF3)),
                  Expanded(child: form),
                ],
              );
            }

            return SingleChildScrollView(
              child: Column(children: [summary, form]),
            );
          },
        ),
      ),
    );
  }
}

String _friendlyCheckoutError(Object error) {
  final message = error.toString();
  if (message.contains('row-level security') &&
      message.contains('conversations')) {
    return 'Your payment record was created, but Supabase blocked opening the chat. Run the new checkout messaging RLS migration, then try again.';
  }
  if (message.contains('PGRST204') && message.contains('conversations')) {
    return 'Your database is missing the checkout chat columns. Run supabase/migrations/20260611_checkout_messaging_rls_and_sale_fix.sql in Supabase, then try again.';
  }
  if (message.contains('row-level security')) {
    return 'Supabase blocked this action with a row-level security policy. Please check the related table policy and try again.';
  }
  return message.replaceFirst('Exception: ', '');
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({
    required this.tool,
    this.request,
    required this.totalDue,
  });

  final ToolModel tool;
  final RentalRequestModel? request;
  final double totalDue;

  @override
  Widget build(BuildContext context) {
    final isRental = request != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isRental ? 'Rent: ${tool.category}' : 'Purchase: ${tool.category}',
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'EGP ${NumberFormat('#,##0.00').format(totalDue)}',
            style: const TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
          if (isRental) ...[
            const SizedBox(height: 4),
            Text(
              'From ${DateFormat('yyyy-MM-dd').format(request!.startDate)} '
              'to ${DateFormat('yyyy-MM-dd').format(request!.endDate)}',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  tool.imageUrl,
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 54,
                    height: 54,
                    color: const Color(0xFFF2F4F7),
                    child: const Icon(Remix.image_line),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tool.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${tool.rentalPeriod} rental',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentForm extends StatelessWidget {
  const _PaymentForm({
    required this.formKey,
    required this.email,
    required this.cardController,
    required this.expiryController,
    required this.cvcController,
    required this.nameController,
    required this.phoneController,
    required this.saveInfo,
    required this.isPaying,
    required this.onSaveInfoChanged,
    required this.onPay,
  });

  final GlobalKey<FormState> formKey;
  final String email;
  final TextEditingController cardController;
  final TextEditingController expiryController;
  final TextEditingController cvcController;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final bool saveInfo;
  final bool isPaying;
  final ValueChanged<bool?> onSaveInfoChanged;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: isPaying ? null : onPay,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00D66F),
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
                child: const Text(
                  'Pay with Link',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 26),
            _DividerLabel(label: 'OR'),
            const SizedBox(height: 24),
            const Text(
              'Contact information',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            _StripeField(
              label: 'Email',
              initialValue: email,
              enabled: false,
              prefixIcon: Remix.mail_line,
              validator: (_) => null,
            ),
            const SizedBox(height: 24),
            const Text(
              'Payment method',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFD7DDE2)),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Remix.bank_card_line, size: 20),
                      SizedBox(width: 10),
                      Text(
                        'Card',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _StripeField(
                    label: 'Card information',
                    controller: cardController,
                    hintText: '4242 4242 4242 4242',
                    keyboardType: TextInputType.number,
                    prefixIcon: Remix.bank_card_line,
                    suffixText: 'VISA',
                    inputFormatters: [CardNumberInputFormatter()],
                    validator: (value) {
                      final digits = (value ?? '').replaceAll(
                        RegExp(r'\D'),
                        '',
                      );
                      if (digits.length < 12) {
                        return 'Enter a valid card number.';
                      }
                      return null;
                    },
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _StripeField(
                          label: 'Expiry',
                          controller: expiryController,
                          hintText: 'MM / YY',
                          keyboardType: TextInputType.datetime,
                          prefixIcon: Remix.calendar_event_line,
                          inputFormatters: [ExpiryDateInputFormatter()],
                          validator: (value) {
                            final digits = (value ?? '').replaceAll(
                              RegExp(r'\D'),
                              '',
                            );
                            if (digits.length != 4) {
                              return 'Use MM/YY.';
                            }
                            final month =
                                int.tryParse(digits.substring(0, 2)) ?? 0;
                            if (month < 1 || month > 12) {
                              return 'Invalid month.';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StripeField(
                          label: 'CVC',
                          controller: cvcController,
                          hintText: 'CVC',
                          keyboardType: TextInputType.number,
                          prefixIcon: Remix.lock_line,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(4),
                          ],
                          validator: (value) {
                            if ((value ?? '').trim().length < 3) {
                              return 'Required.';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _StripeField(
                    label: 'Cardholder name',
                    controller: nameController,
                    hintText: 'Full name on card',
                    prefixIcon: Remix.user_line,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Cardholder name is required.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _StripeField(
                    label: 'Country or region',
                    initialValue: 'Egypt',
                    enabled: false,
                    prefixIcon: Remix.global_line,
                    validator: (_) => null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFD7DDE2)),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  CheckboxListTile(
                    value: saveInfo,
                    onChanged: onSaveInfoChanged,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'Save my information for faster checkout',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: const Text(
                      'Pay securely at ITI Final sandbox and everywhere Link is accepted.',
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _StripeField(
                          label: 'Phone number',
                          controller: phoneController,
                          hintText: '010 01234567',
                          keyboardType: TextInputType.phone,
                          prefixIcon: Remix.phone_line,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9 +]'),
                            ),
                            LengthLimitingTextInputFormatter(14),
                          ],
                          validator: (value) {
                            if ((value ?? '').trim().length < 8) {
                              return 'Enter a valid phone number.';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'By paying, you agree to Link Terms and Privacy.',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 58,
              child: ElevatedButton(
                onPressed: isPaying ? null : onPay,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0570DE),
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
                child: isPaying
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Pay',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Wrap(
                spacing: 16,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Powered by',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const Text(
                    'stripe',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  Text('Terms', style: TextStyle(color: Colors.grey.shade700)),
                  Text(
                    'Privacy',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DividerLabel extends StatelessWidget {
  const _DividerLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.grey.shade300)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(label, style: TextStyle(color: Colors.grey.shade600)),
        ),
        Expanded(child: Divider(color: Colors.grey.shade300)),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.grey.shade700,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _StripeField extends StatelessWidget {
  const _StripeField({
    required this.label,
    this.controller,
    this.initialValue,
    this.hintText,
    this.enabled = true,
    this.keyboardType,
    this.prefixIcon,
    this.suffixText,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.none,
    required this.validator,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hintText;
  final bool enabled;
  final TextInputType? keyboardType;
  final IconData? prefixIcon;
  final String? suffixText;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label(label),
        TextFormField(
          controller: controller,
          initialValue: controller == null ? initialValue : null,
          enabled: enabled,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          textInputAction: TextInputAction.next,
          validator: validator,
          style: TextStyle(
            color: enabled ? const Color(0xFF1F2937) : Colors.grey.shade700,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: TextStyle(
              color: Colors.grey.shade400,
              fontWeight: FontWeight.w500,
            ),
            prefixIcon: prefixIcon == null
                ? null
                : Icon(prefixIcon, size: 20, color: const Color(0xFF667085)),
            suffixIcon: suffixText == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        suffixText!,
                        style: const TextStyle(
                          color: Color(0xFF0570DE),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
            filled: true,
            fillColor: enabled
                ? const Color(0xFFFBFCFE)
                : const Color(0xFFFFFBEA),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
            errorMaxLines: 2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFD7DDE2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFD7DDE2)),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE4E7EC)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFF0570DE),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE87171),
                width: 1.2,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFE87171),
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class CardNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limitedDigits = digits.length > 16 ? digits.substring(0, 16) : digits;
    final buffer = StringBuffer();

    for (var i = 0; i < limitedDigits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(limitedDigits[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class ExpiryDateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limitedDigits = digits.length > 4 ? digits.substring(0, 4) : digits;
    final formatted = limitedDigits.length <= 2
        ? limitedDigits
        : '${limitedDigits.substring(0, 2)}/${limitedDigits.substring(2)}';

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
