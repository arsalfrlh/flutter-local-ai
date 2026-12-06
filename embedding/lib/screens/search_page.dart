import 'package:ailocal/models/product.dart';
import 'package:ailocal/services/ai_service.dart';
import 'package:ailocal/services/qdrant_database.dart';
import 'package:ailocal/widgets/product_card.dart';
import 'package:flutter/material.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _searchController = TextEditingController();

  bool _searching = false;

  bool _hasSearched = false;

  List<Product> _results = [];

  Future<void> _search() async {
    final query = _searchController.text.trim();

    if (query.isEmpty) return;

    setState(() {
      _searching = true;
      _hasSearched = false;
    });

    try {
      // Membuat vector dari query.
      final queryVector = await AiService.instance.embedQuery(
        query,
      );

      // Mencari produk di Qdrant.
      final results = QdrantDatabase.instance.searchProducts(
        queryVector: queryVector,
        limit: 10,
      );

      if (!mounted) return;

      setState(() {
        _results = results;
        _hasSearched = true;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _searching = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Semantic Product Search',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          'Find products using vector similarity.',
          style: TextStyle(
            color: Colors.grey.shade600,
          ),
        ),

        const SizedBox(height: 20),

        TextField(
          controller: _searchController,

          onSubmitted: (_) => _search(),

          decoration: InputDecoration(
            hintText: 'Search product...',
            prefixIcon: const Icon(Icons.search),

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),

            suffixIcon: IconButton(
              onPressed: _searching ? null : _search,
              icon: const Icon(Icons.arrow_forward),
            ),
          ),
        ),

        const SizedBox(height: 20),

        if (_searching)
          const Expanded(
            child: Center(
              child: CircularProgressIndicator(),
            ),
          )

        else if (!_hasSearched)
          const Expanded(
            child: Center(
              child: Text(
                'Enter a product description to search.',
                textAlign: TextAlign.center,
              ),
            ),
          )

        else if (_results.isEmpty)
          const Expanded(
            child: Center(
              child: Text('No products found.'),
            ),
          )

        else ...[
          Text(
            '${_results.length} products found',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Expanded(
            child: ListView.builder(
              itemCount: _results.length,

              itemBuilder: (context, index) {
                return ProductCard(
                  product: _results[index],
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}