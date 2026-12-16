import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/story_limits.dart';

class CommentProvider extends ChangeNotifier {
  final supabase = Supabase.instance.client;
  final ImagePicker picker = ImagePicker();

  List<Map<String, dynamic>> comments = [];
  bool isLoading = false;
  bool isPosting = false;
  String? errorMessage;

  // State for new comment images
  List<XFile> selectedCommentImages = [];

  // State for editing comments
  int? editingCommentId;
  bool isEditing = false;
  List<XFile> selectedEditImages = [];

  /// Resets per-story state when a different story is opened.
  void reset() {
    comments = [];
    selectedCommentImages = [];
    selectedEditImages = [];
    editingCommentId = null;
    isEditing = false;
    errorMessage = null;
    isLoading = true;
  }

  // Load comments for a specific post
  Future<void> loadComments(int postId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final data = await supabase
          .from('comments')
          .select('*, comment_images(*)')
          .eq('post_id', postId)
          .order('created_at', ascending: false); // newest letters first

      final rows = data.map((c) => Map<String, dynamic>.from(c)).toList();
      final userIds = rows
          .map((c) => c['user_id'])
          .whereType<String>()
          .toSet()
          .toList();

      // One query for every author instead of one per comment.
      final names = <dynamic, String>{};
      if (userIds.isNotEmpty) {
        final profiles = await supabase
            .from('profiles')
            .select('id, username')
            .inFilter('id', userIds);
        for (final profile in profiles) {
          names[profile['id']] =
              (profile['username'] as String?) ?? 'Unknown User';
        }
      }
      for (final comment in rows) {
        comment['username'] = names[comment['user_id']] ?? 'Unknown User';
      }

      comments = rows;
    } catch (e) {
      debugPrint('Error loading comments: $e');
      errorMessage = 'Could not load the comments. Pull to try again.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ------------------------------------------------------------ image picks

  Future<List<XFile>> _pickLimited() async {
    final images = await picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    final accepted = <XFile>[];
    for (final image in images.take(kMaxCommentImages)) {
      if (await image.length() <= kMaxImageBytes) accepted.add(image);
    }
    return accepted;
  }

  Future<void> pickCommentImages() async {
    final images = await _pickLimited();
    if (images.isNotEmpty) {
      selectedCommentImages = images;
      notifyListeners();
    }
  }

  void removeCommentImages() {
    selectedCommentImages = [];
    notifyListeners();
  }

  Future<void> pickEditImages() async {
    final images = await _pickLimited();
    if (images.isNotEmpty) {
      selectedEditImages = images;
      notifyListeners();
    }
  }

  Future<List<String>> _upload(List<XFile> files) async {
    final imageUrls = <String>[];
    for (final image in files) {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${image.name}';
      await supabase.storage
          .from('comment-images')
          .uploadBinary(fileName, await image.readAsBytes());
      imageUrls.add(
        supabase.storage.from('comment-images').getPublicUrl(fileName),
      );
    }
    return imageUrls;
  }

  // --------------------------------------------------------------- mutations

  /// Adds a comment. Returns true on success.
  Future<bool> addComment(int postId, String commentText) async {
    final user = supabase.auth.currentUser;
    if (user == null || isPosting) return false;

    isPosting = true;
    notifyListeners();
    try {
      final imageUrls = await _upload(selectedCommentImages);

      final comment = await supabase
          .from('comments')
          .insert({
            'post_id': postId,
            'user_id': user.id,
            'comment': commentText.trim(),
          })
          .select()
          .single();

      if (imageUrls.isNotEmpty) {
        await supabase.from('comment_images').insert([
          for (final url in imageUrls)
            {'comment_id': comment['id'], 'image_url': url},
        ]);
      }

      selectedCommentImages = [];
      await loadComments(postId);
      return true;
    } catch (e) {
      debugPrint('Error adding comment: $e');
      return false;
    } finally {
      isPosting = false;
      notifyListeners();
    }
  }

  /// Deletes a comment and its images. Returns true on success.
  Future<bool> deleteComment(int commentId, int postId) async {
    try {
      await supabase
          .from('comment_images')
          .delete()
          .eq('comment_id', commentId);
      await supabase.from('comments').delete().eq('id', commentId);
      await loadComments(postId);
      return true;
    } catch (e) {
      debugPrint('Error deleting comment: $e');
      return false;
    }
  }

  Future<bool> deleteCommentImage(int imageId, int postId) async {
    try {
      await supabase.from('comment_images').delete().eq('id', imageId);
      await loadComments(postId);
      return true;
    } catch (e) {
      debugPrint('Error deleting comment image: $e');
      return false;
    }
  }

  void setEditingComment(int commentId) {
    editingCommentId = commentId;
    isEditing = true;
    selectedEditImages = [];
    notifyListeners();
  }

  void clearEditState() {
    editingCommentId = null;
    isEditing = false;
    selectedEditImages = [];
    notifyListeners();
  }

  /// Saves the comment being edited. Returns true on success.
  Future<bool> updateComment(int postId, String commentText) async {
    if (editingCommentId == null) return false;

    try {
      await supabase
          .from('comments')
          .update({'comment': commentText.trim()})
          .eq('id', editingCommentId!);

      if (selectedEditImages.isNotEmpty) {
        final imageUrls = await _upload(selectedEditImages);
        await supabase.from('comment_images').insert([
          for (final url in imageUrls)
            {'comment_id': editingCommentId!, 'image_url': url},
        ]);
      }

      clearEditState();
      await loadComments(postId);
      return true;
    } catch (e) {
      debugPrint('Error updating comment: $e');
      return false;
    }
  }
}
