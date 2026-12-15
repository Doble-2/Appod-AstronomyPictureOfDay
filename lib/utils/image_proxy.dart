import 'package:flutter/foundation.dart';
import 'package:nasa_apod/data/nasa.dart';

/// Utilidad para mitigar problemas CORS en Flutter Web con imágenes remotas.
///
/// Configura un proxy pasando una variable de entorno en build/run:
///   flutter run -d chrome --dart-define=IMAGE_PROXY=https://tu-proxy.example.com/?u=
/// El proxy debe:
///  1. Aceptar la URL destino en un parámetro (ej: ?u=URL_ENCODED) o concatenada.
///  2. Reenviar la petición y añadir cabecera: Access-Control-Allow-Origin: *
///  3. Opcional: añadir User-Agent de navegador para evitar bloqueos.
///
/// Ejemplo Cloudflare Worker:
/// ```js
/// export default { async fetch(req) {
///   const u=new URL(req.url).searchParams.get('u');
///   if(!u) return new Response('missing u',{status:400});
///   const r=await fetch(u,{headers:{'User-Agent':'Mozilla/5.0'}});
///   const h=new Headers(r.headers); h.set('Access-Control-Allow-Origin','*');
///   return new Response(r.body,{status:r.status,headers:h}); } }
/// ```
///
/// Si no se define IMAGE_PROXY o no estamos en web, se retorna la URL original.
// Variable de entorno esperada: IMAGE_PROXY_BASE_URL
// Ej: --dart-define=IMAGE_PROXY_BASE_URL=https://proxycp.onrender.com/proxy-img?url=
// Se prioriza la variable compile-time directa y como respaldo ApiConstants.imageProxyBaseUrl
const String _envImageProxy = String.fromEnvironment('IMAGE_PROXY_BASE_URL', defaultValue: '');

String get _kImageProxyBase {
  // Si se pasó por --dart-define gana esa.
  if (_envImageProxy.isNotEmpty) return _envImageProxy;
  // Respaldo (no debería cambiar en runtime)
  return ApiConstants.imageProxyBaseUrl;
}

String proxiedImageUrl(String url) {
  if (!kIsWeb) return url;
  // NASA's image host lets browsers read it directly, and proxies get a 403.
  if (url.startsWith('https://assets.science.nasa.gov/')) return url;
  final base = _kImageProxyBase;
  if (base.isEmpty) return url;
  // Si termina en '=' (caso ?url=) concatenamos la URL codificada
  if (base.endsWith('=')) {
    return '$base${Uri.encodeComponent(url)}';
  }
  // Si contiene '?' pero no termina en '=' asumimos que el backend espera URI codificada al final
  if (base.contains('?')) {
    return '$base${Uri.encodeComponent(url)}';
  }
  // Caso base: simple concatenación (asegurar slash si falta)
  return '$base${base.endsWith('/') ? '' : '/'}${Uri.encodeFull(url)}';
}

/// Devuelve una URL de imagen renderizable para un APOD.
/// - Videos de YouTube → thumbnail estático (img.youtube.com), sin proxy.
/// - Imágenes → [proxiedImageUrl].
String apodImageUrl(String url) {
  final youtubeId = _youtubeVideoId(url);
  if (youtubeId != null) {
    return 'https://img.youtube.com/vi/$youtubeId/hqdefault.jpg';
  }
  return proxiedImageUrl(url);
}

/// Resolves the best displayable image or thumbnail URL for an APOD record.
///
/// For videos, prefers YouTube static thumbnails or `thumbnail_url` extracted
/// from `wp:featuredmedia`. Returns `null` when a video has no real thumbnail.
String? apodMediaThumbnailUrl(Map? apod, {int? width}) {
  if (apod == null) return null;
  final url = (apod['url'] ?? '') as String;
  final thumb = (apod['thumbnail_url'] ?? '') as String;
  final isVideo = apod['media_type'] == 'video';
  String? resolved;
  if (isVideo) {
    final yt = _youtubeVideoId(url);
    if (yt != null) {
      resolved = 'https://img.youtube.com/vi/$yt/hqdefault.jpg';
    } else if (thumb.isNotEmpty) {
      resolved = proxiedImageUrl(thumb);
    }
  } else if (url.isNotEmpty) {
    resolved = apodImageUrl(url);
  } else if (thumb.isNotEmpty) {
    resolved = proxiedImageUrl(thumb);
  }
  if (resolved == null || resolved.isEmpty) return null;
  if (width != null && resolved.contains('w=1280')) {
    return resolved.replaceFirst('w=1280', 'w=$width');
  }
  return resolved;
}

String? _youtubeVideoId(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  if (uri.host.contains('youtu.be')) {
    return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
  }
  if (uri.host.contains('youtube.com')) {
    final v = uri.queryParameters['v'];
    if (v != null && v.isNotEmpty) return v;
    final embedIdx = uri.pathSegments.indexOf('embed');
    if (embedIdx != -1 && uri.pathSegments.length > embedIdx + 1) {
      return uri.pathSegments[embedIdx + 1];
    }
    final shortsIdx = uri.pathSegments.indexOf('shorts');
    if (shortsIdx != -1 && uri.pathSegments.length > shortsIdx + 1) {
      return uri.pathSegments[shortsIdx + 1];
    }
  }
  return null;
}
