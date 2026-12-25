import 'package:flutter/material.dart';

import '../services/app_updater.dart';

/// Sits above the whole app. Shows a small card when a newer app is out, and a
/// full-screen block when this version is too old to keep using.
class UpdateGate extends StatelessWidget {
  const UpdateGate({super.key, required this.updater, required this.child, required this.hindi});

  final AppUpdater updater;
  final Widget child;
  final bool hindi;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: updater,
    builder: (BuildContext context, _) {
      if (!updater.visible || updater.info == null) return child;
      final UpdateInfo i = updater.info!;
      final bool required = updater.state == UpdateState.required || (updater.state != UpdateState.available && updater.state != UpdateState.failed && i.minVersionCode > updater.installedCode);
      final bool busy = updater.state == UpdateState.downloading || updater.state == UpdateState.installing;
      final String title = hindi ? 'नया अपडेट आया है' : 'A new update is ready';
      final String sub = <String>[if (i.notes(hindi).isNotEmpty) i.notes(hindi), hindi ? 'साइज़ लगभग ${i.sizeMb.toStringAsFixed(0)} MB' : 'About ${i.sizeMb.toStringAsFixed(0)} MB'].join('\n');
      final Widget action = busy
          ? Row(
              children: <Widget>[
                Expanded(child: LinearProgressIndicator(value: updater.state == UpdateState.installing ? null : updater.progress / 100)),
                const SizedBox(width: 12),
                Text(updater.state == UpdateState.installing ? (hindi ? 'इंस्टॉल हो रहा है…' : 'Installing…') : '${updater.progress}%'),
              ],
            )
          : Wrap(
              spacing: 8,
              children: <Widget>[
                FilledButton(onPressed: updater.install, child: Text(updater.state == UpdateState.failed ? (hindi ? 'दोबारा कोशिश' : 'Try again') : (hindi ? 'अपडेट करो' : 'Update now'))),
                if (!required) TextButton(onPressed: updater.state == UpdateState.failed ? updater.dismissFailure : updater.later, child: Text(hindi ? 'बाद में' : 'Later')),
              ],
            );
      final Widget failure = updater.state == UpdateState.failed || updater.error != null
          ? Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                updater.error == 'permission'
                    ? (hindi ? 'इंस्टॉल की इजाज़त दें: Settings में "इस स्रोत से इंस्टॉल" चालू करें।' : 'Allow installs: turn on "Install from this source" in Settings.')
                    : (hindi ? 'अपडेट नहीं हो पाया। इंटरनेट देखकर दोबारा करें।' : 'Could not update. Check the internet and try again.'),
                style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w700),
              ),
            )
          : const SizedBox.shrink();
      if (required) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(Icons.system_update, size: 56),
                    const SizedBox(height: 16),
                    Text(hindi ? 'अपडेट ज़रूरी है' : 'Update required', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    Text(hindi ? 'ऐप का यह पुराना वर्ज़न अब नहीं चलेगा। अपडेट करने में एक मिनट लगता है।' : 'This old version no longer works. Updating takes a minute.'),
                    const SizedBox(height: 8),
                    Text(sub),
                    const SizedBox(height: 16),
                    failure,
                    action,
                  ],
                ),
              ),
            ),
          ),
        );
      }
      return Stack(
        children: <Widget>[
          child,
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Material(
                  elevation: 8,
                  borderRadius: BorderRadius.circular(16),
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const Icon(Icons.system_update_alt),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(sub, style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 10),
                        failure,
                        action,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
