import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Shares or copies plain text. Behind a provider so tests can swap in a
/// fake.
final shareServiceProvider = Provider<ShareService>(
  (ref) => const ShareService(),
);

class ShareService {
  const ShareService();

  /// Opens the system share sheet. Returns false when it couldn't open.
  Future<bool> shareText(String text, {String? subject}) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(text: text, subject: subject),
      );
      return result.status != ShareResultStatus.unavailable;
    } catch (error) {
      debugPrint('ShareService: could not share: $error');
      return false;
    }
  }

  Future<void> copyText(String text) =>
      Clipboard.setData(ClipboardData(text: text));
}
