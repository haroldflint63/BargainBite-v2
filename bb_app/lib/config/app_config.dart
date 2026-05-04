/// Central, type-safe runtime configuration.
///
/// All secrets and environment-specific values are injected at build time via
/// `--dart-define`. Never commit real keys to source.
///
/// Example:
///   flutter run --dart-define=COHERE_API_KEY=xxx \
///               --dart-define=GOOGLE_MAPS_API_KEY=yyy \
///               --dart-define=DB_HOST=db.example.com
library;

class AppConfig {
  AppConfig._();

  // -------- AI providers --------
  static const String cohereApiKey = String.fromEnvironment(
    'COHERE_API_KEY',
    defaultValue: '',
  );
  static const String cohereModel = String.fromEnvironment(
    'COHERE_MODEL',
    defaultValue: 'command-r-plus-08-2024',
  );
  static const String cohereBaseUrl = String.fromEnvironment(
    'COHERE_BASE_URL',
    defaultValue: 'https://api.cohere.com/v2/chat',
  );
  static const String huggingFaceApiKey = String.fromEnvironment(
    'HUGGINGFACE_API_KEY',
    defaultValue: '',
  );

  /// OCR.space API key — leave empty to use the public `helloworld` demo key.
  /// Sign up free (no card) at https://ocr.space/ocrapi for a 25k req/month
  /// production key.
  static const String ocrSpaceApiKey = String.fromEnvironment(
    'OCR_SPACE_API_KEY',
    defaultValue: '',
  );

  // Groq — ultra-fast LLM inference for live UI hints.
  static const String groqApiKey = String.fromEnvironment(
    'GROQ_API_KEY',
    defaultValue: '',
  );
  static const String groqModel = String.fromEnvironment(
    'GROQ_MODEL',
    defaultValue: 'llama-3.1-8b-instant',
  );
  static const String groqBaseUrl = String.fromEnvironment(
    'GROQ_BASE_URL',
    defaultValue: 'https://api.groq.com/openai/v1/chat/completions',
  );

  // Pinecone — semantic search & rerank (https://app.pinecone.io).
  static const String pineconeApiKey = String.fromEnvironment(
    'PINECONE_API_KEY',
    defaultValue: '',
  );
  static const String pineconeRerankUrl = String.fromEnvironment(
    'PINECONE_RERANK_URL',
    defaultValue: 'https://api.pinecone.io/rerank',
  );
  static const String pineconeRerankModel = String.fromEnvironment(
    'PINECONE_RERANK_MODEL',
    defaultValue: 'bge-reranker-v2-m3',
  );

  // -------- Maps --------
  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: '',
  );

  // -------- Database --------
  static const String dbHost = String.fromEnvironment('DB_HOST', defaultValue: '');
  static const int dbPort = int.fromEnvironment('DB_PORT', defaultValue: 5432);
  static const String dbName = String.fromEnvironment('DB_NAME', defaultValue: '');
  static const String dbUser = String.fromEnvironment('DB_USER', defaultValue: '');
  static const String dbPassword = String.fromEnvironment('DB_PASSWORD', defaultValue: '');

  // Supabase — managed Postgres + auth + realtime (https://supabase.com).
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get hasDatabase =>
      dbHost.isNotEmpty && dbName.isNotEmpty && dbUser.isNotEmpty;
  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  static bool get hasCohere => cohereApiKey.isNotEmpty;
  static bool get hasHuggingFace => huggingFaceApiKey.isNotEmpty;
  static bool get hasMaps => googleMapsApiKey.isNotEmpty;
  static bool get hasGroq => groqApiKey.isNotEmpty;
  static bool get hasOcr => ocrSpaceApiKey.isNotEmpty;
  static bool get hasPinecone => pineconeApiKey.isNotEmpty;

  // -------- Tunables --------
  static const Duration aiRequestTimeout = Duration(seconds: 15);
  static const int aiMaxRetries = 2;
  static const int aiHistoryWindow = 10;
  static const int aiMaxTokens = 500;
}
