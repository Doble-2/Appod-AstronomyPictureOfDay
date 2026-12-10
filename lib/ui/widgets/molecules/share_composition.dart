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
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(AppTheme.radiusSheet)),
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      i10n.share.toUpperCase(),
                      style: AppTheme.monoStyle(context, size: 10.5, color: tokens.accentLabel),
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
                icon: AppIconGlyph(AppGlyph.shareUp, size: 15, color: tokens.background),
                label: Text(i10n.share),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shareable composition card combining uncropped photography, Geist display,
/// full attribution, Analemma coordinate detail, and official non-affiliation notice.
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
    final locale = Localizations.localeOf(context).languageCode;
    final isEs = locale == 'es';
    final cleanCredit = credit?.replaceAll('\n', ' ').trim() ?? '';
    final parsed = DateTime.tryParse(date);
    final dayStamp = parsed == null
        ? date
        : '${isEs ? 'Día' : 'Day'} ${parsed.difference(DateTime(parsed.year, 1, 1)).inDays + 1}';

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF090B10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x3682A0FF)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const BrandLockup(variant: BrandVariant.solar, markSize: 20),
                const Spacer(),
                Text(
                  '$dayStamp · ${shortDate(date, locale)}',
                  style: const TextStyle(
                    fontFamily: AppTheme.fontUI,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    fontFeatures: AppTheme.tabular,
                    color: Color(0xFF9AA4C0),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusHero),
              child: AspectRatio(
                aspectRatio: isVideo ? 16 / 9 : 16 / 10,
                child: ApodImage(
                  url: imageUrl,
                  thumbnailUrl: thumbnailUrl,
                  isVideo: isVideo,
                  fit: BoxFit.contain,
                  background: const Color(0xFF06070B),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: AppTheme.editorialDisplay(
                context,
                size: 24,
                height: 1.10,
                color: const Color(0xFFF3F5FA),
              ),
            ),
            if (cleanCredit.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${i10n.imageCredit}: $cleanCredit',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: const Color(0xFFC2CAE0)),
              ),
            ],
            const SizedBox(height: 14),
            Container(height: 1, color: const Color(0x1AE8EEFF)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    i10n.unofficialNotice.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: AppTheme.fontUI,
                      fontSize: 10,
                      letterSpacing: 0.45,
                      color: Color(0xFF9AA4C0),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  date,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontUI,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    fontFeatures: AppTheme.tabular,
                    color: Color(0xFF82A0FF),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
