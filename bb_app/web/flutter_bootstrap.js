{{flutter_js}}
{{flutter_build_config}}

// Starts without Flutter's own service worker. On a slow connection that one
// delays the first page by four seconds and downloads the app twice.
// service_worker.js replaces it.
_flutter.loader.load();
