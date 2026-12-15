import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/utils/image_proxy.dart';
import 'package:web/web.dart' as web;

/// Descarga en web: fetch de la imagen → blob → descarga real con nombre de
/// archivo. El atributo `download` de un anchor no funciona cross-origin, por
/// eso se usa un ObjectURL local.
Future<void> saveNetworkImage(BuildContext context, String imageUrl, String title) async {
  try {
    final url = apodImageUrl(imageUrl);
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    if (response.bodyBytes.isEmpty) throw Exception('Sin datos');

    final mime = response.headers['content-type']?.split(';').first.trim();
    final blob = web.Blob(
      <web.BlobPart>[response.bodyBytes.toJS].toJS,
      mime != null && mime.isNotEmpty
          ? web.BlobPropertyBag(type: mime)
          : web.BlobPropertyBag(),
    );

    final sanitizedTitle = _sanitize(title);
    final objectUrl = web.URL.createObjectURL(blob);
    try {
      web.HTMLAnchorElement()
        ..href = objectUrl
        ..download = '$sanitizedTitle.jpg'
        ..click();
    } finally {
      web.URL.revokeObjectURL(objectUrl);
    }

    if (context.mounted) {
      Toaster.of(context).show(
        AppLocalizations.of(context)!.downloadStarted,
        icon: Icons.download_done_rounded,
      );
    }
  } catch (e) {
    if (context.mounted) {
      Toaster.of(context).show(
        AppLocalizations.of(context)!.downloadFailed,
        icon: Icons.error_outline_rounded,
        tone: ToastTone.error,
      );
    }
  }
}

String _sanitize(String input) => input.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
