/// Global configuration for the OpenStore client.
///
/// The backend contract is documented in the OpenStore API spec; the client
/// only ever talks to the endpoints listed here and tolerates the
/// `{success, data?, error?}` envelope described in that contract.
abstract final class AppConfig {
  /// Application display name.
  static const String appName = 'OpenStore';

  /// Base URL of the OpenStore backend.
  ///
  /// Defaults to the local development server. Set [baseUrl] (for example
  /// from `--dart-define=API_BASE=...`) before shipping to production.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'http://localhost:8080',
  );

  /// Production URL placeholder (used when `API_BASE` is provided at build
  /// time, kept here so it is discoverable and greppable).
  static const String productionBaseUrl = 'https://openstore-api.onrender.com';

  /// API version prefix shared by every endpoint.
  static const String apiPrefix = '/api/v1';

  /// Timeout applied to every outbound request.
  static const Duration requestTimeout = Duration(seconds: 8);

  /// Timeout for the initial index bootstrap before falling back to demo data.
  static const Duration startupTimeout = Duration(seconds: 5);

  /// Endpoint paths, relative to [baseUrl] + [apiPrefix].
  static const String indexEndpoint = '/index';
  static const String trendingEndpoint = '/trending';
  static const String newEndpoint = '/new';
  static const String healthEndpoint = '/health';

  static String itemEndpoint(String id) => '/items/$id';

  /// Redirects to GitHub's source-code archive for [id] (HEAD.zip).
  static String sourceZipEndpoint(String id) => '/items/$id/source.zip';
  static String categoryEndpoint(String category) => '/category/$category';
  static const String downloadEndpoint = '/download';
}
