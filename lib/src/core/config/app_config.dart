class AppConfig {
  const AppConfig({required this.supabaseUrl, required this.supabaseAnonKey});

  const AppConfig.environment()
    : supabaseUrl = const String.fromEnvironment('SUPABASE_URL'),
      supabaseAnonKey = const String.fromEnvironment('SUPABASE_ANON_KEY');

  final String supabaseUrl;
  final String supabaseAnonKey;

  bool get isDemo {
    final url = Uri.tryParse(supabaseUrl.trim());
    final key = supabaseAnonKey.trim();
    return url == null ||
        !const {'http', 'https'}.contains(url.scheme) ||
        url.host.isEmpty ||
        url.host == 'your-project-ref.supabase.co' ||
        key.isEmpty ||
        key.toUpperCase() == 'YOUR-ANON-PUBLIC-KEY';
  }
}
