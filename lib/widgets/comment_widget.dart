import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CommentWidget extends StatefulWidget {
  final int mangaId;

  const CommentWidget({super.key, required this.mangaId});

  @override
  State<CommentWidget> createState() => _CommentWidgetState();
}

class _CommentWidgetState extends State<CommentWidget> {
  List<dynamic> _comments = [];
  bool _isLoading = true;
  String? _errorMessage;
  final TextEditingController _commentController = TextEditingController();
  int? _replyingTo;

  @override
  void initState() {
    super.initState();
    _fetchComments();
  }

  Future<void> _fetchComments() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await http.post(
        Uri.parse('https://ubaya.cloud/flutter/160421146/comments.php'),
        body: {'manga_id': widget.mangaId.toString()},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['result'] == 'success') {
          setState(() {
            _comments = data['data'] ?? [];
          });
        } else {
          setState(() {
            _errorMessage = data['message'] ?? 'Failed to load comments';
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

  Future<void> _postComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return;

    setState(() => _commentController.clear());

    try {
      final body = {
        'manga_id': widget.mangaId.toString(),
        'user_id': userId,
        'comment_text': text,
      };
      if (_replyingTo != null) {
        body['parent_comment_id'] = _replyingTo.toString();
      }

      final response = await http.post(
        Uri.parse('https://ubaya.cloud/flutter/160421146/comments.php'),
        body: body,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['result'] == 'success') {
          setState(() => _replyingTo = null);
          await _fetchComments();
        }
      }
    } catch (e) {
      debugPrint('Error posting comment: $e');
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Comments',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        _buildCommentInput(),
        const SizedBox(height: 12),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else if (_errorMessage != null)
          Text(_errorMessage!, style: const TextStyle(color: Colors.red))
        else if (_comments.isEmpty)
          const Text('No comments yet. Be the first!',
              style: TextStyle(color: Colors.grey))
        else
          ..._comments.map((comment) => _CommentTile(
                comment: comment,
                mangaId: widget.mangaId,
                onReply: (commentId) {
                  setState(() => _replyingTo = commentId);
                },
                onRefresh: _fetchComments,
              )),
      ],
    );
  }

  Widget _buildCommentInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_replyingTo != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Text('Replying to comment #$_replyingTo',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => setState(() => _replyingTo = null),
                  child: const Text('Cancel',
                      style: TextStyle(fontSize: 12, color: Colors.red)),
                ),
              ],
            ),
          ),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _commentController,
                decoration: InputDecoration(
                  hintText: _replyingTo != null
                      ? 'Write a reply...'
                      : 'Write a comment...',
                  border: const OutlineInputBorder(),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                maxLines: null,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _postComment,
              icon: const Icon(Icons.send, color: Colors.deepPurple),
            ),
          ],
        ),
      ],
    );
  }
}

class _CommentTile extends StatelessWidget {
  final dynamic comment;
  final int mangaId;
  final Function(int) onReply;
  final VoidCallback onRefresh;

  const _CommentTile({
    required this.comment,
    required this.mangaId,
    required this.onReply,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final replies = comment['replies'] as List<dynamic>? ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 14,
                  child: Icon(Icons.person, size: 16),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        comment['user_name'] ?? comment['user_id'],
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Text(
                        comment['created_at'] ?? '',
                        style:
                            const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(comment['comment_text'] ?? ''),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () => onReply(comment['comment_id']),
              child: const Text('Reply',
                  style: TextStyle(
                      fontSize: 12,
                      color: Colors.deepPurple,
                      fontWeight: FontWeight.w600)),
            ),
            if (replies.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...replies.map((reply) => Padding(
                    padding: const EdgeInsets.only(left: 16, top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 10,
                              child: Icon(Icons.person, size: 12),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    reply['user_name'] ?? reply['user_id'],
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12),
                                  ),
                                  Text(
                                    reply['created_at'] ?? '',
                                    style: const TextStyle(
                                        fontSize: 10, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(reply['comment_text'] ?? '',
                            style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}
