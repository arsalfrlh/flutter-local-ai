import 'package:ailocal/screens/multi_embed_page.dart';
import 'package:ailocal/screens/products_page.dart';
import 'package:ailocal/screens/search_page.dart';
import 'package:flutter/material.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  final List<String> _titles = [
    'Product Catalog',
    'Multi Embed',
    'Vector Search',
  ];

  Widget _getPage() {
    switch (_selectedIndex) {
      case 0:
        return const ProductsPage();

      case 1:
        return const MultiEmbedPage();

      default:
        return const SearchPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _getPage(),
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,

        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },

        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Products',
          ),

          NavigationDestination(
            icon: Icon(Icons.layers_outlined),
            selectedIcon: Icon(Icons.layers),
            label: 'Multi Embed',
          ),

          NavigationDestination(
            icon: Icon(Icons.search),
            selectedIcon: Icon(Icons.travel_explore),
            label: 'Search',
          ),
        ],
      ),
    );
  }
}