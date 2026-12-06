import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import '../models/app_version_info.dart';

class UpdateCheckResult {
  final bool hasUpdate;
  final bool isMandatory;
  final String currentVersion;
  final AppVersionInfo? versionInfo;

  const UpdateCheckResult({
    required this.hasUpdate,
    required this.isMandatory,
    required this.currentVersion,
    this.versionInfo,
  });
}

/// Checks Firestore `app_config/version` for Android APK updates and
/// `/version.json` on Web for live browser refresh notifications.
class UpdateService {
  final FirebaseFirestore _firestore;

  UpdateService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<UpdateCheckResult> checkForUpdate() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;
      final currentBuild = int.tryParse(packageInfo.buildNumber) ?? 1;

      if (kIsWeb) {
        final webHasNewer = await _checkWebVersionJson(
          currentVersion: currentVersion,
          currentBuild: currentBuild,
        );
        return UpdateCheckResult(
          hasUpdate: webHasNewer,
          isMandatory: false,
          currentVersion: currentVersion,
        );
      }

      final doc =
          await _firestore.collection('app_config').doc('version').get();
      if (!doc.exists || doc.data() == null) {
        return UpdateCheckResult(
          hasUpdate: false,
          isMandatory: false,
          currentVersion: currentVersion,
        );
      }

      final info = AppVersionInfo.fromMap(doc.data()!);
      final hasUpdate = info.isNewerThan(currentVersion, currentBuild);
      final mandatory =
          hasUpdate && (info.isMandatory || info.isBelowMinimum(currentVersion));

      return UpdateCheckResult(
        hasUpdate: hasUpdate,
        isMandatory: mandatory,
        currentVersion: currentVersion,
        versionInfo: info,
      );
    } catch (_) {
      return const UpdateCheckResult(
        hasUpdate: false,
        isMandatory: false,
        currentVersion: '',
      );
    }
  }

  Future<bool> _checkWebVersionJson({
    required String currentVersion,
    required int currentBuild,
  }) async {
    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final uri = Uri.base.resolve('version.json?t=$ts');
      final response = await http.get(uri);
      if (response.statusCode != 200) return false;

      final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
      final remoteVersion = (jsonMap['version'] as String?) ?? currentVersion;
      final remoteBuild =
          int.tryParse('${jsonMap['build_number'] ?? currentBuild}') ??
              currentBuild;

      final cmp =
          AppVersionInfo.compareSemanticVersions(remoteVersion, currentVersion);
      if (cmp > 0) return true;
      if (cmp == 0 && remoteBuild > currentBuild) return true;
      return false;
    } catch (_) {
      return false;
    }
  }
}
