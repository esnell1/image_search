import 'dart:convert';
import 'package:flutter/material.dart';
import 'dart:async'; // Import this for the Timer
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'secrets.dart';  // Import the secrets file

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Image Search Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'Image Search'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = ''; // Store the search query here
  Timer? _debounce;
  final List<String> _imageList = []; // List to hold image URLs
  final ScrollController _scrollController = ScrollController();
  final String _unsplashAccessKey = unsplashAccessKey; // Unsplash API key
  int _currentPage = 1; // Track the current page for pagination

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll); // Infinite scroll listener
  }

  // Triggered when the user scrolls to the bottom
  void _onScroll() {
    if (_scrollController.position.pixels == _scrollController.position.maxScrollExtent) {
      _loadMoreImages();
    }
  }

  // Fetches images from Unsplash
  Future<void> _loadMoreImages() async {
    if (_query.isEmpty) return; // Don't fetch if query is empty

    final url = Uri.parse("https://api.unsplash.com/search/photos");
    
    // Create query parameters for the search
    final uri = url.replace(queryParameters: {
      "query": _query,
      "per_page": "10", // Fetch 10 images per request 
      "page" : _currentPage.toString(), 
    });

    final response = await http.get(
      uri,
      headers: {
        "Accept-Version": "v1",
        "Authorization": "Client-ID $_unsplashAccessKey",
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final results = data['results'] as List;

      if (results.isNotEmpty) {
        setState(() {
          _imageList.addAll([
            for (var image in results) image['urls']['regular'] as String
          ]);
        });
      }
    } else {
      //print("Error: ${response.statusCode} - ${response.body}");
    }
    _currentPage++; // Increment the page for the next request
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll); // Clean up the scroll listener
    _scrollController.dispose();
    _debounce?.cancel(); // Cancel debounce timer
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: Icon(Icons.search),
            onPressed: () {
              // Optionally show the search bar when clicked
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            // Search bar
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search...',
                border: OutlineInputBorder(),
              ),
              onChanged: (query) {
                // Cancel the previous timer if there's one already running
                if (_debounce?.isActive ?? false) _debounce?.cancel();

                // Start a new timer for 1.5 seconds
                _debounce = Timer(Duration(milliseconds: 1500), () {
                  setState(() {
                    _query = query; // Update the query after 1.5 seconds of inactivity
                    _imageList.clear(); // Clear the current images for the new query
                    _loadMoreImages(); // Load images based on the new query
                  });
                });
              },
            ),
            //SizedBox(height: 10),
            //Text('Searching for: $_query'), // Display current search query

            // Scrollable image list
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                itemCount: _imageList.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: CachedNetworkImage(
                      imageUrl: _imageList[index], // Use CachedNetworkImage to load the image
                      placeholder: (context, url) => CircularProgressIndicator(),
                      errorWidget: (context, url, error) => Icon(Icons.error),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}