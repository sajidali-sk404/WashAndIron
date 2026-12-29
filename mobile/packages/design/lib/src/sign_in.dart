import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets.dart';

enum _Step { phone, code, name }

/// Mobile number, one-time code, and a name for new customers.
class SignInFlow extends ConsumerStatefulWidget {
  const SignInFlow({
    required this.title,
    required this.hint,
    required this.onDone,
    this.askName = true,
    this.check,
    this.onCancel,
    this.header,
    this.google = false,
    super.key,
  });
  final String title;
  final String hint;
  final bool askName;

  /// Runs after the code is accepted. Throwing keeps the person here.
  final Future<void> Function()? check;
  final VoidCallback onDone;
  final VoidCallback? onCancel;
  final Widget? header;

  /// Offers Google next to the phone number. The number is still confirmed
  /// afterwards, because the rider needs it.
  final bool google;
  @override
  ConsumerState<SignInFlow> createState() => _SignInFlowState();
}

class _SignInFlowState extends ConsumerState<SignInFlow> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  _Step _step = _Step.phone;
  String _sentTo = '';
  String? _error;

  /// Signed in with Google: the code adds a number to that account.
  bool _adding = false;
  StreamSubscription<String?>? _signedIn;

  @override
  void initState() {
    super.initState();
    if (widget.google) {
      // The browser brings the person back here.
      _signedIn = ref.read(authRepositoryProvider).userChanges.listen((user) {
        if (user != null && _step == _Step.phone && !_adding) {
          unawaited(_try(_next));
        }
      });
    }
    // The app was closed after the code but before the name was given.
    if (!widget.google &&
        widget.askName &&
        ref.read(authRepositoryProvider).userId != null) {
      _step = _Step.name;
    }
  }

  @override
  void dispose() {
    unawaited(_signedIn?.cancel());
    _phone.dispose();
    _code.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _try(Future<void> Function() run) async {
    setState(() => _error = null);
    try {
      await run();
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = errorText(context.tr, errorCode(error)));
      }
    }
  }

  Future<void> _send() async {
    final phone = parseSaudiMobile(_phone.text);
    if (phone == null) {
      setState(() => _error = context.tr.invalidPhone);
      return;
    }
    await _try(() async {
      await ref.read(authRepositoryProvider).sendCode(phone, adding: _adding);
      if (!mounted) return;
      setState(() {
        _sentTo = phone;
        _code.clear();
        _step = _Step.code;
      });
    });
  }

  /// Asks for whatever the account still lacks, or finishes.
  Future<void> _next() async {
    final auth = ref.read(authRepositoryProvider);
    final profile = await auth.profile();
    if (!mounted) return;
    if (widget.askName && profile.phone == null) {
      setState(() {
        _adding = true;
        _step = _Step.phone;
      });
    } else if (widget.askName && (profile.fullName?.trim().isEmpty ?? true)) {
      _name.text = auth.suggestedName ?? '';
      setState(() => _step = _Step.name);
    } else {
      widget.onDone();
    }
  }

  Future<void> _useAnother() => _try(() async {
    await ref.read(authRepositoryProvider).signOut();
    if (mounted) setState(() => _adding = false);
  });

  Future<void> _verify() async {
    if (digitsOnly(_code.text).length != 6) {
      setState(() => _error = context.tr.eWrongOtp);
      return;
    }
    await _try(() async {
      final auth = ref.read(authRepositoryProvider);
      await auth.verifyCode(_sentTo, _code.text, adding: _adding);
      await widget.check?.call();
      await _next();
    });
  }

  Future<void> _saveName() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.tr.nameRequired);
      return;
    }
    await _try(() async {
      await ref.read(authRepositoryProvider).saveName(name);
      if (mounted) widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.tr;
    Widget field(
      TextEditingController c,
      String label, {
      TextInputType? type,
      Iterable<String>? fill,
      bool ltr = false,
      TextStyle? style,
      int? max,
    }) => TextField(
      key: ValueKey(_step),
      controller: c,
      autofocus: true,
      keyboardType: type,
      autofillHints: fill,
      maxLength: max,
      textDirection: ltr ? TextDirection.ltr : null,
      style: style,
      textAlign: style == null ? TextAlign.start : TextAlign.center,
      onChanged: (_) {
        if (_error != null) setState(() => _error = null);
      },
      decoration: InputDecoration(
        labelText: label,
        errorText: _error,
        counterText: '',
      ),
    );
    final (children, actions) = switch (_step) {
      _Step.phone => (
        [
          Text(
            _adding ? l.addPhoneTitle : widget.title,
            style: context.text.headlineMedium,
          ),
          Text(
            _adding ? l.addPhoneHint : widget.hint,
            style: context.text.bodyLarge,
          ),
          field(
            _phone,
            l.mobileNumber,
            type: TextInputType.phone,
            fill: const [AutofillHints.telephoneNumber],
            ltr: true,
          ),
        ],
        [
          ActionButton(label: l.sendCode, onPressed: _send),
          if (_adding)
            TextButton(onPressed: _useAnother, child: Text(l.signInAnother))
          else if (widget.google)
            ActionButton(
              label: l.continueGoogle,
              outlined: true,
              onPressed: ref.read(authRepositoryProvider).signInWithGoogle,
            ),
          if (widget.onCancel != null)
            TextButton(onPressed: widget.onCancel, child: Text(l.notNow)),
        ],
      ),
      _Step.code => (
        [
          Text(l.enterCode, style: context.text.headlineMedium),
          Wrap(
            spacing: 6,
            children: [
              Text(l.codeSentTo, style: context.text.bodyLarge),
              Ltr(_sentTo, style: context.text.titleMedium),
            ],
          ),
          field(
            _code,
            l.codeLabel,
            type: TextInputType.number,
            fill: const [AutofillHints.oneTimeCode],
            ltr: true,
            max: 6,
            style: context.text.headlineMedium?.copyWith(letterSpacing: 8),
          ),
        ],
        [
          ActionButton(label: l.continueAction, onPressed: _verify),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(onPressed: _send, child: Text(l.resendCode)),
              TextButton(
                onPressed: () => setState(() {
                  _step = _Step.phone;
                  _error = null;
                }),
                child: Text(l.changeNumber),
              ),
            ],
          ),
        ],
      ),
      _Step.name => (
        [
          Text(l.nameTitle, style: context.text.headlineMedium),
          Text(l.nameHint, style: context.text.bodyLarge),
          field(
            _name,
            l.name,
            type: TextInputType.name,
            fill: const [AutofillHints.name],
            max: 120,
          ),
        ],
        [ActionButton(label: l.createAccount, onPressed: _saveName)],
      ),
    };
    return PageBody(actions: actions, children: [?widget.header, ...children]);
  }
}
