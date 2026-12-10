import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/configuration/app_info.dart';
import '../../../app/dependencies.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/widgets/error_state_view.dart';
import '../../../core/widgets/loading_view.dart';
import '../../../core/widgets/responsive_content.dart';

class PrivacyPolicyPage extends ConsumerStatefulWidget {
  const PrivacyPolicyPage({super.key});

  @override
  ConsumerState<PrivacyPolicyPage> createState() => _PrivacyPolicyPageState();
}

class _PrivacyPolicyPageState extends ConsumerState<PrivacyPolicyPage> {
  var _reloadToken = 0;

  Future<String> _load() =>
      rootBundle.loadString(AppInfo.privacyPolicyAsset);

  Uri get _hostedUrl {
    final override = ref.read(appConfigProvider).privacyPolicyUrl;
    return override ?? AppInfo.privacyPolicyUrl;
  }

  Future<void> _openHosted() async {
    final url = _hostedUrl;
    final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open ${url.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy'),
        actions: [
          TextButton(
            onPressed: _openHosted,
            child: const Text('Open hosted'),
          ),
        ],
      ),
      body: FutureBuilder<String>(
        key: ValueKey(_reloadToken),
        future: _load(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView(label: 'Loading privacy policy');
          }
          if (snapshot.hasError || snapshot.data == null) {
            return ErrorStateView(
              message: 'The privacy policy could not be loaded.',
              onRetry: () => setState(() => _reloadToken += 1),
            );
          }
          return ResponsiveContent(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Hosted copy',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SelectableText(
                    _hostedUrl.toString(),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SelectableText(
                    snapshot.data!,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
