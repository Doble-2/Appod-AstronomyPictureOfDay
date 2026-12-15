import 'package:flutter/material.dart';
import 'package:nasa_apod/l10n/app_localizations.dart';
import 'package:nasa_apod/ui/brand/brand_mark.dart';
import 'package:nasa_apod/ui/theme/app_theme.dart';
import 'package:nasa_apod/ui/theme/app_tokens.dart';
import 'package:nasa_apod/ui/widgets/app_icons.dart';
import 'package:nasa_apod/ui/widgets/common.dart';
import 'package:nasa_apod/ui/widgets/molecules/share_apod.dart';
import 'package:nasa_apod/utils/apod_dates.dart';

/// Opens an editorial shareable composition card previewing the plate, title,
/// attribution, unofficial NASA notice, and Analemma meridian mark before sharing.
Future<void> showShareCompositionSheet(
  BuildContext context, {
  required String title,
  required String date,
  required String imageUrl,
  String? thumbnailUrl,
  bool isVideo = false,
  String? credit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.72),
    constraints: const BoxConstraints(maxWidth: 500),
    builder: (_) => _ShareSheet(
      title: title,
      date: date,
      imageUrl: imageUrl,
      thumbnailUrl: thumbnailUrl,
      isVideo: isVideo,
      credit: credit,
    ),
  );
}

class _ShareSheet extends StatelessWidget {
  final String title;
  final String date;
  final String imageUrl;
  final String? thumbnailUrl;
  final bool isVideo;
  final String? credit;

  const _ShareSheet({
    required this.title,
    required this.date,
    required this.imageUrl,
    this.thumbnailUrl,
    required this.isVideo,
    this.credit,
  });

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final showHandle = MediaQuery.sizeOf(context).width < 600;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusSheet)),
      child: Container(
        decoration: BoxDecoration(
          color: tokens.surface,
          border: Border(top: BorderSide(color: tokens.border)),
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          20 + MediaQuery.of(context).padding.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (showHandle) ...[
                Center(
                  child: Container(
                    width: 36,
                    height: 3,
                    decoration: BoxDecoration(
                      color: tokens.hairlineHi,
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      i10n.share.toUpperCase(),
                      style: AppTheme.monoStyle(context,
                          size: 10.5, color: tokens.accentLabel),
                    ),
                  ),
                  IconButton(
                    tooltip: i10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ShareComposition(
                title: title,
                date: date,
                imageUrl: imageUrl,
                thumbnailUrl: thumbnailUrl,
                isVideo: isVideo,
                credit: credit,
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  shareApod(
                    context,
                    title: title,
                    date: date,
                    imageUrl: imageUrl,
                    credit: credit,
                  );
                },
                icon: AppIconGlyph(AppGlyph.shareUp,
                    size: 15, color: tokens.onAction),
                label: Text(i10n.share),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Exhibition poster with an uncropped plate, attribution and colophon.
class ShareComposition extends StatelessWidget {
  final String title;
  final String date;
  final String imageUrl;
  final String? thumbnailUrl;
  final bool isVideo;
  final String? credit;

  const ShareComposition({
    super.key,
    required this.title,
    required this.date,
    required this.imageUrl,
    this.thumbnailUrl,
    this.isVideo = false,
    this.credit,
  });

  @override
  Widget build(BuildContext context) {
    final i10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final locale = Localizations.localeOf(context).languageCode;
    final isEs = locale == 'es';
    final cleanCredit = credit?.replaceAll('\n', ' ').trim() ?? '';
    final parsed = DateTime.tryParse(date);
    final ordinal = parsed == null
        ? null
        : DateTime.utc(parsed.year, parsed.month, parsed.day)
                .difference(DateTime.utc(parsed.year))
                .inDays +
            1;
    final stamp = ordinal == null
        ? date
        : '${isEs ? 'Día' : 'Day'} ${ordinal.toString().padLeft(3, '0')} · ${shortDate(date, locale)}';

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Container(
        decoration: BoxDecoration(
          color: tokens.background,
          border: Border.all(color: tokens.hairlineHi),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                const BrandLockup(markSize: 20),
                Text(
                  stamp.toUpperCase(),
                  style: AppTheme.monoStyle(context, letterSpacing: 0.35),
                ),
              ],
            ),
            const SizedBox(height: 16),
            CustomPaint(
              foregroundPainter: PlateRegistrationPainter(
                  color: tokens.hairlineHi, crosshairs: true),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: AspectRatio(
                  aspectRatio: isVideo ? 16 / 9 : 16 / 10,
                  child: ApodImage(
                    url: imageUrl,
                    thumbnailUrl: thumbnailUrl,
                    isVideo: isVideo,
                    fit: BoxFit.contain,
                    background: AppTokens.dark.background,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: AppTheme.editorialDisplay(
                context,
                size: 32,
                height: 1.02,
              ),
            ),
            if (cleanCredit.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${i10n.imageCredit}: $cleanCredit',
                style: AppTheme.monoStyle(context, letterSpacing: 0.2),
              ),
            ],
            const SizedBox(height: 14),
            Divider(color: tokens.border, height: 1),
            const SizedBox(height: 10),
            Text(
              i10n.unofficialNotice.toUpperCase(),
              style: AppTheme.monoStyle(context, size: 10, letterSpacing: 0.45),
            ),
          ],
        ),
      ),
    );
  }
}

/// Optical registration marks around a photograph or its mat.
class PlateRegistrationPainter extends CustomPainter {
  final Color color;
  final bool crosshairs;

  const PlateRegistrationPainter(
      {required this.color, this.crosshairs = false});

  @override
  void paint(Canvas canvas, Size size) {
    final tail = crosshairs ? 3.0 : 0.0;
    final bounds = (Offset.zero & size).deflate(tail + 0.5);
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 1;

    void corner(Offset point, double x, double y) {
      canvas.drawLine(
          point - Offset(x * tail, 0), point + Offset(x * 12, 0), stroke);
      canvas.drawLine(
          point - Offset(0, y * tail), point + Offset(0, y * 12), stroke);
    }

    corner(bounds.topLeft, 1, 1);
    corner(bounds.topRight, -1, 1);
    corner(bounds.bottomLeft, 1, -1);
    corner(bounds.bottomRight, -1, -1);
  }

  @override
  bool shouldRepaint(PlateRegistrationPainter oldDelegate) =>
      color != oldDelegate.color || crosshairs != oldDelegate.crosshairs;
}
