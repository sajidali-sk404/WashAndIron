import 'package:core/core.dart';
import 'package:design/design.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import '../../state.dart';

/// Progress by order number and mobile number, without an account. Photos,
/// prices and approval need sign-in.
class TrackForm extends ConsumerStatefulWidget {
  const TrackForm({super.key});
  @override
  ConsumerState<TrackForm> createState() => _TrackFormState();
}

class _TrackFormState extends ConsumerState<TrackForm> {
  final _number = TextEditingController();
  final _phone = TextEditingController();
  String? _phoneError;
  String? _numberError;
  TrackedOrder? _order;

  @override
  void dispose() {
    _number.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    final l = context.tr;
    final phone = parseSaudiMobile(_phone.text);
    final number = digitsOnly(_number.text);
    setState(() {
      _order = null;
      _numberError = number.isEmpty ? l.requiredField : null;
      _phoneError = phone == null ? l.invalidPhone : null;
    });
    if (phone == null || number.isEmpty) return;
    final order = await ref
        .read(customerRepositoryProvider)
        .track(number, phone);
    if (mounted) setState(() => _order = order);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    final order = _order;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(l.trackTitle, style: context.text.titleLarge),
        Text(l.trackHint, style: context.text.bodyLarge),
        TextField(
          controller: _number,
          textDirection: TextDirection.ltr,
          textInputAction: TextInputAction.next,
          maxLength: 20,
          decoration: InputDecoration(
            labelText: l.trackNumber,
            hintText: 'WI-1001',
            errorText: _numberError,
            counterText: '',
          ),
        ),
        TextField(
          controller: _phone,
          textDirection: TextDirection.ltr,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          maxLength: 20,
          decoration: InputDecoration(
            labelText: l.mobileNumber,
            errorText: _phoneError,
            counterText: '',
          ),
        ),
        ActionButton(label: l.trackShow, onPressed: _find),
        if (order != null)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    Ltr(order.number, style: context.text.titleMedium),
                    StatusPill(order.status),
                  ],
                ),
                if (order.service case final service?)
                  ValueRow(l.service, service.of(arabic: context.isArabic)),
                ValueRow(
                  l.pickupTime,
                  Fmt.date(
                    DateTime.parse(order.pickupDate),
                    arabic: context.isArabic,
                  ),
                ),
                if (order.status == OrderStatus.awaitingConfirmation)
                  Text(l.trackApprove, style: context.text.bodyLarge),
              ],
            ),
          ),
      ],
    );
  }
}
