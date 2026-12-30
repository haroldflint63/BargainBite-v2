import '../../services/ai_proxy_client.dart';
import '../data/recipe.dart';
import '../data/recipes.dart';
import 'bm25.dart';
import 'search_request.dart';

/// Recipes, best first. [byMeaning] is false when only words were compared.
typedef RecipeResults = ({List<Recipe> recipes, bool byMeaning});

/// Finds recipes for a request in ordinary words, such as "cold soup for a hot
/// day".
///
/// The server compares the meaning of the request with every recipe. Without a
/// connection, BM25 keyword ranking in the app takes over. Merging the two, and
/// reranking the result, both scored worse than meaning alone: see
/// `evals/results/search.json`.
class RecipeRetriever {
  RecipeRetriever({AiProxyClient? client})
      : _client = client ?? AiProxyClient();

  final AiProxyClient _client;

  static const _maxQuery = 300;

  static final _keywords = Bm25<Recipe>(SampleRecipes.all, _keywordText);

  /// The name counts three times and the tags twice.
  static String _keywordText(Recipe r) =>
      '${r.name} ${r.name} ${r.name} ${r.tags.join(' ')} ${r.tags.join(' ')} '
      '${r.summary ?? ''} ${r.ingredients.join(' ')}';

  /// Only recipes that pass [allow] and what [query] rules out are returned.
  /// Code makes that check, so a close match can never get around a student's
  /// diet, allergens or equipment.
  Future<RecipeResults> search(String query,
      {bool Function(Recipe r)? allow}) async {
    final request = SearchRequest(query);
    final text = request.ranking;
    // "No peanuts" is only a filter. There is nothing to compare.
    final byMeaning =
        text.isEmpty ? SampleRecipes.all : await rankByMeaning(text);
    return (
      recipes: [
        for (final r in byMeaning ?? rankByWords(text))
          if (request.allows(r) && (allow == null || allow(r))) r,
      ],
      byMeaning: byMeaning != null,
    );
  }

  List<Recipe> rankByWords(String query) => _keywords.search(query);

  /// The same request always gets the same answer, so it is asked once.
  final _known = <String, List<Recipe>>{};

  /// Every recipe, closest first, or null when the server did not answer.
  Future<List<Recipe>?> rankByMeaning(String query) async {
    final text = query.trim().toLowerCase();
    if (_known[text] case final known?) return known;
    if (!_client.isConfigured || text.isEmpty) return null;
    final body = await _client.post(
        'semantic',
        {
          'query':
              text.length > _maxQuery ? text.substring(0, _maxQuery) : text,
        },
        retries: 0);
    final results = body?['results'];
    if (results is! List) return null;
    final recipes = [
      for (final r in results)
        if (r case {'id': final String id})
          if (SampleRecipes.byId(id) case final recipe?) recipe,
    ];
    return recipes.isEmpty ? null : _known[text] = recipes;
  }

  void dispose() => _client.dispose();
}
