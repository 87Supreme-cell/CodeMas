import 'package:http/http.dart' as http;

import 'http_client_io.dart' if (dart.library.js_interop) 'http_client_web.dart'
    as platform;

/// The HTTP client the AI teacher uses. On the web it is a fetch-based
/// client, because the default browser client buffers the whole response
/// and so can't stream a reply.
http.Client createHttpClient() => platform.createHttpClient();
