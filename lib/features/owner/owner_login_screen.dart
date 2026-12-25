import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../l10n/l10n.dart';
import '../../services/owner_session.dart';
import '../../widgets/common.dart';

/// Sign in as the shop owner with a one-time code texted to the shop number.
class OwnerLoginScreen extends StatefulWidget {
  const OwnerLoginScreen({super.key});

  @override
  State<OwnerLoginScreen> createState() => _OwnerLoginScreenState();
}

class _OwnerLoginScreenState extends State<OwnerLoginScreen> {
  final TextEditingController _phone = TextEditingController(text: OwnerConfig.phones.first);
  final TextEditingController _code = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  String _message(String code, bool hi) => switch (code) {
        'badPhone' => hi ? 'सही 10 अंकों का मोबाइल नंबर डालो।' : 'Enter a valid 10-digit mobile number.',
        'notOwner' => hi ? 'यह नंबर दुकान के मालिक का नहीं है।' : 'This number is not the shop owner\'s.',
        'badCode' => hi ? 'कोड ग़लत है। दोबारा देखो।' : 'That code is wrong. Check and try again.',
        'tooMany' => hi ? 'बहुत बार कोशिश हो गई। थोड़ी देर बाद करो।' : 'Too many tries. Please wait a while.',
        _ => hi ? 'कोड नहीं भेजा जा सका। इंटरनेट देखो और दोबारा करो।' : 'Could not send the code. Check the internet and try again.',
      };

  @override
  Widget build(BuildContext context) {
    final bool hi = context.isHindi;
    final OwnerSession s = context.read<OwnerSession>();
    return Scaffold(
      appBar: AppBar(title: Text(hi ? 'मालिक लॉगिन' : 'Owner sign-in')),
      body: MaxWidth(
        child: ListenableBuilder(
          listenable: s,
          builder: (BuildContext context, _) {
            if (s.isOwner) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) context.go(Routes.owner);
              });
            }
            final bool codeStep = s.status == OwnerStatus.codeSent;
            return ListView(
              padding: const EdgeInsets.all(20),
              children: <Widget>[
                Text(
                  hi ? 'ऑर्डर और नोटिफ़िकेशन पाने के लिए अपने नंबर से लॉगिन करो।' : 'Sign in with your number to receive orders and notifications.',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                if (!s.available)
                  InfoBanner(
                    text: hi ? 'इस ऐप में क्लाउड अभी चालू नहीं है (Firebase सेटअप बाक़ी)।' : 'The cloud is not switched on in this build yet (Firebase setup pending).',
                    icon: Icons.cloud_off_outlined,
                    color: Colors.orange,
                  )
                else ...<Widget>[
                  TextField(
                    controller: _phone,
                    enabled: !codeStep,
                    keyboardType: TextInputType.phone,
                    inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                    decoration: InputDecoration(prefixText: '+91  ', labelText: hi ? 'मोबाइल नंबर' : 'Mobile number'),
                  ),
                  if (codeStep) ...<Widget>[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _code,
                      keyboardType: TextInputType.number,
                      autofocus: true,
                      inputFormatters: <TextInputFormatter>[FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                      decoration: InputDecoration(labelText: hi ? 'SMS में आया 6 अंकों का कोड' : '6-digit code from the SMS'),
                    ),
                  ],
                  if (s.error != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(_message(s.error!, hi), style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w700)),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: s.busy ? null : () => codeStep ? s.verify(_code.text) : s.sendCode(_phone.text),
                    child: s.busy
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(codeStep ? (hi ? 'लॉगिन करो' : 'Sign in') : (hi ? 'कोड भेजो' : 'Send code')),
                  ),
                  if (codeStep) TextButton(onPressed: s.busy ? null : () => s.sendCode(_phone.text), child: Text(hi ? 'कोड दोबारा भेजो' : 'Resend code')),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
