import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Preview counterpart of the account's remembered discovery language.
final previewDiscoveryLanguageProvider =
    NotifierProvider<PreviewDiscoveryLanguage, String?>(
      PreviewDiscoveryLanguage.new,
    );

class PreviewDiscoveryLanguage extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? language) => state = language;
}
