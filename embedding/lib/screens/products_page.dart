import 'package:ailocal/models/product.dart';
import 'package:ailocal/services/qdrant_database.dart';
import 'package:ailocal/widgets/product_card.dart';
import 'package:flutter/material.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  List<Product> _products = [];

  bool _loading = true;

  String? _error;

  @override
  void initState() {
    super.initState();

    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final products = QdrantDatabase.instance.getProducts();

      if (!mounted) return;

      setState(() {
        _products = products;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'My Products',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),

            IconButton(
              onPressed: _loading ? null : _loadProducts,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : _error != null
                  ? Center(
                      child: Text(_error!),
                    )
                  : _products.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 60,
                                color: Colors.grey,
                              ),

                              SizedBox(height: 12),

                              Text('No products found.'),

                              Text(
                                'Add products from Multi Embed.',
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _products.length,

                          itemBuilder: (context, index) {
                            return ProductCard(
                              product: _products[index],
                            );
                          },
                        ),
        ),
      ],
    );
  }
}