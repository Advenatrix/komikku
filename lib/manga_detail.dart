import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'widgets/comment_widget.dart';

class MangaDetailScreen extends StatefulWidget {
  final int mangaId;
  final String mangaTitle;

  const MangaDetailScreen({
    super.key,
    required this.mangaId,
    required this.mangaTitle,
  });

  @override
  State<MangaDetailScreen> createState() => _MangaDetailScreenState();
}

class _MangaDetailScreenState extends State<MangaDetailScreen> {
  Map<String, dynamic>? _manga;
  bool _isLoading = true;
  String? _errorMessage;
  double _userRating = 0;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.post(
        Uri.parse('https://ubaya.cloud/flutter/160421146/manga_detail.php'),
        body: {'manga_id': widget.mangaId.toString()},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['result'] == 'success') {
          setState(() {
            _manga = data['data'];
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

  Future<void> _submitRating(double rating) async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return;

    try {
      final response = await http.post(
        Uri.parse('https://ubaya.cloud/flutter/160421146/rate_manga.php'),
        body: {
          'manga_id': widget.mangaId.toString(),
          'user_id': userId,
          'rating': rating.toInt().toString(),
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['result'] == 'success') {
          setState(() => _userRating = rating);
          await _fetchDetail();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Rating submitted!')),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('Error submitting rating: $e');
    }
  }

  Widget _buildRatingStars(double rating, {bool interactive = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starValue = index + 1.0;
        return GestureDetector(
          onTap: interactive ? () => _submitRating(starValue) : null,
          child: Icon(
            starValue <= rating
                ? Icons.star
                : (starValue - 0.5 <= rating ? Icons.star_half : Icons.star_border),
            color: Colors.amber,
            size: interactive ? 32 : 18,
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.mangaTitle),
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
              onPressed: _fetchDetail,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_manga == null) {
      return const Center(child: Text('Manga not found'));
    }

    final pages = _manga!['pages'] as List<dynamic>? ?? [];
    final avgRating = double.tryParse(_manga!['avg_rating'].toString()) ?? 0;
    final totalRatings = int.tryParse(_manga!['total_ratings'].toString()) ?? 0;

    return RefreshIndicator(
      onRefresh: _fetchDetail,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover image
            if (_manga!['cover_url'] != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  _manga!['cover_url'],
                  height: 250,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 250,
                    color: Colors.deepPurple.shade100,
                    child: const Icon(Icons.book,
                        color: Colors.deepPurple, size: 60),
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // Title
            Text(
              _manga!['title'] ?? '',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),

            // Author
            Text(
              'by ${_manga!['author'] ?? 'Unknown'}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 8),

            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _statusColor(_manga!['status']).withOpacity(0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _manga!['status'] ?? 'Unknown',
                style: TextStyle(
                  fontSize: 12,
                  color: _statusColor(_manga!['status']),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Rating
            Row(
              children: [
                _buildRatingStars(avgRating),
                const SizedBox(width: 8),
                Text(
                  '${avgRating.toStringAsFixed(1)} ($totalRatings ratings)',
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Interactive rating
            const Text('Your Rating:',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            _buildRatingStars(_userRating, interactive: true),
            const SizedBox(height: 16),

            // Description
            if (_manga!['description'] != null &&
                (_manga!['description'] as String).isNotEmpty) ...[
              const Text('Description',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                _manga!['description'],
                style: const TextStyle(fontSize: 14, height: 1.5),
              ),
              const SizedBox(height: 20),
            ],

            // Pages section
            const Text('Pages',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (pages.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No pages available yet',
                      style: TextStyle(color: Colors.grey)),
                ),
              )
            else
              ...pages.map((page) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        page['image_url'],
                        width: double.infinity,
                        fit: BoxFit.fitWidth,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Container(
                            height: 300,
                            alignment: Alignment.center,
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                      loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) => Container(
                          height: 300,
                          color: Colors.grey.shade200,
                          alignment: Alignment.center,
                          child: const Icon(Icons.broken_image,
                              size: 48, color: Colors.grey),
                        ),
                      ),
                    ),
                  )),

            const SizedBox(height: 24),

            // Comments section
            CommentWidget(mangaId: widget.mangaId),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String? status) {
    switch (status?.toLowerCase()) {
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
}
