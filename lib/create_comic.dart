import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';

class CreateComicScreen extends StatefulWidget {
  const CreateComicScreen({super.key});

  @override
  State<CreateComicScreen> createState() => _CreateComicScreenState();
}

class _CreateComicScreenState extends State<CreateComicScreen> {
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _descController = TextEditingController();
  File? _coverImage;
  List<File> _pageImages = [];
  List<int> _selectedCategories = [];
  List<Category> _categories = [];
  bool _isUploading = false;
  bool _isLoadingCategories = true;
  String _uploadStatus = '';

  @override
  void initState() {
    super.initState();
    _fetchCategories();
  }

  Future<void> _fetchCategories() async {
    try {
      final response = await http.post(
        Uri.parse('https://ubaya.cloud/flutter/160421146/categories.php'),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['result'] == 'success') {
          final List<dynamic> json = data['data'] ?? [];
          setState(() {
            _categories = json.map((j) => Category.fromJson(j)).toList();
            _isLoadingCategories = false;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    }
  }

  Future<void> _pickCover() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source != null) {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: source, maxWidth: 800, imageQuality: 80);
      if (picked != null) {
        setState(() {
          _coverImage = File(picked.path);
        });
      }
    }
  }

  Future<void> _pickPages() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery (select multiple)'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source != null) {
      final picker = ImagePicker();
      if (source == ImageSource.gallery) {
        final picked = await picker.pickMultiImage(maxWidth: 800, imageQuality: 80);
        if (picked.isNotEmpty) {
          setState(() {
            _pageImages.addAll(picked.map((f) => File(f.path)));
          });
        }
      } else {
        final picked = await picker.pickImage(source: ImageSource.camera, maxWidth: 800, imageQuality: 80);
        if (picked != null) {
          setState(() {
            _pageImages.add(File(picked.path));
          });
        }
      }
    }
  }

  void _removePage(int index) {
    setState(() {
      _pageImages.removeAt(index);
    });
  }

  Future<void> _submit() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title is required')),
      );
      return;
    }

    if (_coverImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cover image is required')),
      );
      return;
    }

    if (_selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one category')),
      );
      return;
    }

    if (_pageImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one comic page')),
      );
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadStatus = 'Creating comic...';
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');

      // Step 1: Create manga
      final createResponse = await http.post(
        Uri.parse('https://ubaya.cloud/flutter/160421146/create_manga.php'),
        body: {
          'title': _titleController.text.trim(),
          'author': _authorController.text.trim(),
          'description': _descController.text.trim(),
          'user_id': userId ?? '',
          'category_ids': _selectedCategories.join(','),
        },
      );

      if (createResponse.statusCode != 200) {
        throw Exception('Failed to create manga');
      }

      final createData = json.decode(createResponse.body);
      debugPrint('Create manga response: $createData');

      if (createData['result'] != 'success') {
        throw Exception(createData['message'] ?? 'Failed to create manga');
      }

      final mangaId = createData['manga_id'];

      // Step 2: Upload cover if selected
      if (_coverImage != null) {
        setState(() => _uploadStatus = 'Uploading cover...');
        final bytes = await _coverImage!.readAsBytes();
        final base64Image = base64Encode(bytes);

        final coverResponse = await http.post(
          Uri.parse('https://ubaya.cloud/flutter/160421146/upload_image.php'),
          body: {
            'manga_id': mangaId.toString(),
            'type': 'cover',
            'image': base64Image,
          },
        );

        debugPrint('Cover upload response: ${coverResponse.body}');
      }

      // Step 3: Upload pages if selected
      for (int i = 0; i < _pageImages.length; i++) {
        setState(() => _uploadStatus = 'Uploading page ${i + 1}/${_pageImages.length}...');
        final bytes = await _pageImages[i].readAsBytes();
        final base64Image = base64Encode(bytes);

        final pageResponse = await http.post(
          Uri.parse('https://ubaya.cloud/flutter/160421146/upload_image.php'),
          body: {
            'manga_id': mangaId.toString(),
            'type': 'page',
            'page_number': (i + 1).toString(),
            'image': base64Image,
          },
        );

        debugPrint('Page ${i + 1} upload response: ${pageResponse.body}');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Comic created with ${_pageImages.length} pages!')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() {
        _isUploading = false;
        _uploadStatus = '';
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Create Comic'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cover Image
            GestureDetector(
              onTap: _pickCover,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: _coverImage != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(_coverImage!, fit: BoxFit.cover),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo, size: 48, color: Colors.grey),
                          SizedBox(height: 8),
                          Text('Tap to add cover image *',
                              style: TextStyle(color: Colors.grey)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // Title
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 12),

            // Author
            TextField(
              controller: _authorController,
              decoration: const InputDecoration(
                labelText: 'Author',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 12),

            // Description
            TextField(
              controller: _descController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),

            // Categories
            const Text(
              'Categories *',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _isLoadingCategories
                ? const Center(child: CircularProgressIndicator())
                : Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: _categories.map((cat) {
                      final isSelected = _selectedCategories.contains(cat.id);
                      return FilterChip(
                        label: Text(cat.name),
                        selected: isSelected,
                        selectedColor: Colors.deepPurple.shade100,
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _selectedCategories.add(cat.id);
                            } else {
                              _selectedCategories.remove(cat.id);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
            const SizedBox(height: 20),

            // Page Images
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pages *',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: _pickPages,
                  icon: const Icon(Icons.add_photo_alternate),
                  label: const Text('Add Pages'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_pageImages.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Text('No pages added yet',
                      style: TextStyle(color: Colors.grey)),
                ),
              )
            else
              SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _pageImages.length,
                  itemBuilder: (context, index) {
                    return Stack(
                      children: [
                        Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 80,
                          child: Column(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.file(
                                    _pageImages[index],
                                    fit: BoxFit.cover,
                                    width: 80,
                                  ),
                                ),
                              ),
                              Text(
                                'P${index + 1}',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 2,
                          child: GestureDetector(
                            onTap: () => _removePage(index),
                            child: Container(
                              decoration: const BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                              ),
                              padding: const EdgeInsets.all(2),
                              child: const Icon(Icons.close,
                                  size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            const SizedBox(height: 24),

            // Submit
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isUploading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                ),
                child: _isUploading
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(_uploadStatus,
                              style: const TextStyle(fontSize: 11)),
                        ],
                      )
                    : const Text('Create Comic', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
