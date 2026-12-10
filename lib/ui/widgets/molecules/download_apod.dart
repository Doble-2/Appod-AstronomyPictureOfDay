// Exporta implementación específica según plataforma.
export 'download_apod_io.dart'
  if (dart.library.js_interop) 'download_apod_web.dart';
