import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'manga_detail.dart';

class Manga {
  final int id;
  final String title;
  final String author;
  final String status;
  final String? coverUrl;
  final String? description;
  final double avgRating;
  final int totalRatings;

  Manga({
    required this.id,
    required this.title,
    required this.author,
    required this.status,
    this.coverUrl,
    this.description,
    this.avgRating = 0,
    this.totalRatings = 0,
  });

  factory Manga.fromJson(Map<String, dynamic> json) {
    return Manga(
      id: int.tryParse(json['manga_id'].toString()) ?? 0,
      title: json['title'] ?? '',
      author: json['author'] ?? 'Unknown',
      status: json['status'] ?? 'Ongoing',
      coverUrl: json['cover_url'],
      description: json['description'],
      avgRating: double.tryParse(json['avg_rating'].toString()) ?? 0,
      totalRatings: int.tryParse(json['total_ratings'].toString()) ?? 0,
    );
  }
}

class MangaListScreen extends StatefulWidget {
  final int categoryId;
  final String categoryName;

  const MangaListScreen({
    super.key,
    required this.categoryId,
    required this.categoryName,
  });

  @override
  State<MangaListScreen> createState() => _MangaListScreenState();
}

class _MangaListScreenState extends State<MangaListScreen> {
  List<Manga> _mangaList = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchManga();
  }

  Future<void> _fetchManga() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.post(
        Uri.parse('https://ubaya.cloud/flutter/160421146/mangalist.php'),
        body: {'category_id': widget.categoryId.toString()},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        debugPrint('Manga API response: $data');
        if (data['result'] == 'success') {
          final List<dynamic> mangaJson = data['data'] ?? [];
          setState(() {
            _mangaList = mangaJson.map((j) => Manga.fromJson(j)).toList();
          });
        } else {
          setState(() {
            _errorMessage = data['message'] ?? 'Failed to load manga';
          });
        }
      } else {
        setState(() {
          _errorMessage = 'Server error: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Connection error: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.categoryName),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchManga,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_mangaList.isEmpty) {
      return const Center(
        child: Text('No manga found in this category'),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchManga,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _mangaList.length,
        itemBuilder: (context, index) {
          final manga = _mangaList[index];
          return _MangaCard(manga: manga);
        },
      ),
    );
  }
}

class _MangaCard extends StatelessWidget {
  final Manga manga;

  const _MangaCard({required this.manga});

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'ongoing':
        return Colors.green;
      case 'completed':
        return Colors.blue;
      case 'hiatus':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  Widget _buildRatingStars(double rating) {
    final fullStars = rating.floor();
    final hasHalf = (rating - fullStars) >= 0.5;
    final emptyStars = 5 - fullStars - (hasHalf ? 1 : 0);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(
          fullStars,
          (_) => const Icon(Icons.star, size: 14, color: Colors.amber),
        ),
        if (hasHalf)
          const Icon(Icons.star_half, size: 14, color: Colors.amber),
        ...List.generate(
          emptyStars,
          (_) => const Icon(Icons.star_border, size: 14, color: Colors.amber),
        ),
        const SizedBox(width: 4),
        Text(
          '${rating.toStringAsFixed(1)}',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MangaDetailScreen(
                mangaId: manga.id,
                mangaTitle: manga.title,
              ),
            ),
          );
        },
        child: Row(
          children: [
            // Poster
            SizedBox(
              width: 100,
              height: 140,
              child: manga.coverUrl != null
                  ? Image.network(
                      manga.coverUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.deepPurple.shade100,
                        child: const Icon(
                          Icons.book,
                          color: Colors.deepPurple,
                          size: 40,
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.deepPurple.shade100,
                      child: const Icon(
                        Icons.book,
                        color: Colors.deepPurple,
                        size: 40,
                      ),
                    ),
            ),
            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      manga.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      manga.author,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildRatingStars(manga.avgRating),
                        const SizedBox(width: 8),
                        Text(
                          '(${manga.totalRatings})',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor(manga.status).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        manga.status,
                        style: TextStyle(
                          fontSize: 11,
                          color: _statusColor(manga.status),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}