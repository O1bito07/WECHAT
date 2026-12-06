import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/app_colors.dart';
import '../services/update_service.dart';

/// Displays a WECHAT-branded update dialog for Android APK updates or Web refresh.
Future<void> showUpdateDialogIfNeeded({
  required BuildContext context,
  required UpdateCheckResult result,
}) async {
  if (!result.hasUpdate || !context.mounted) return;

  final info = result.versionInfo;
  await showDialog<void>(
    context: context,
    barrierDismissible: !result.isMandatory,
    builder: (dialogContext) => PopScope(
      canPop: !result.isMandatory,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.accentMint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.system_update_rounded,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'WECHAT UPDATE AVAILABLE',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('A new version of WECHAT is ready!'),
            if (info != null) ...[
              const SizedBox(height: 10),
              Text(
                'Latest Version: ${info.latestVersion}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryGreen,
                ),
              ),
              if (info.releaseNotes.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  "What's New:",
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                ...info.releaseNotes.map(
                  (note) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• '),
                        Expanded(child: Text(note)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
            if (result.isMandatory) ...[
              const SizedBox(height: 12),
              const Text(
                'This update is required to continue using WECHAT securely.',
                style: TextStyle(
                  color: AppColors.errorRed,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (!result.isMandatory)
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('LATER'),
            ),
          FilledButton(
            onPressed: () async {
              final url = info?.apkDownloadUrl ?? '';
              if (url.isNotEmpty) {
                final uri = Uri.parse(url);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
                if (dialogContext.mounted && !result.isMandatory) {
                  Navigator.of(dialogContext).pop();
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Downloading WECHAT APK. Open the downloaded file to update — your chats and login are preserved.',
                      ),
                    ),
                  );
                }
              } else if (dialogContext.mounted) {
                Navigator.of(dialogContext).pop();
              }
            },
            child: const Text('UPDATE NOW'),
          ),
        ],
      ),
    ),
  );
}
