import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../utils/story_blocks.dart';
import '../utils/categories.dart';
import '../widgets/category_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/story_limits.dart';
import '../providers/post_provider.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_publish_checklist.dart';
import '../widgets/story_preview.dart';
import '../widgets/bugle/bugle_text_field.dart';
import '../widgets/bugle/bugle_web_divider.dart';
import '../widgets/web_painter.dart';
import '../theme/app_theme.dart';

class CreatePostScreen extends StatefulWidget {
  final int? id;
  final String? title;
  final String? subtitle;
  final String? content;

  /// Photos already on the story when editing: `{id, url}` in cover order.
  final List<Map<String, dynamic>> images;
  final String? category;
  final bool allowReactions;
  final bool isPinned;

  const CreatePostScreen({
    super.key,
    this.id,
    this.title,
    this.subtitle,
    this.content,
    this.images = const [],
    this.category,
    this.allowReactions = true,
    this.isPinned = false,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final subtitleController = TextEditingController();
  final contentController = TextEditingController();
  final ImagePicker picker = ImagePicker();

  List<XFile> selectedImages = [];
  List<Uint8List> selectedImageBytes = [];
  bool isSaving = false;
  String? selectedCategory;
  bool allowReactions = true;
  bool isPinned = false;

  /// Photos already on the story, minus any the author removed.
  List<Map<String, dynamic>> existingImages = [];
  final List<int> removedImageIds = [];

  @override
  void initState() {
    super.initState();
    isPinned = widget.isPinned;
    existingImages = [...widget.images];
    selectedCategory = widget.category;
    allowReactions = widget.allowReactions;
    titleController.text = widget.title ?? '';
    subtitleController.text = widget.subtitle ?? '';
    contentController.text = widget.content ?? '';
    titleController.addListener(_onChecklistChanged);
    subtitleController.addListener(_onChecklistChanged);
    contentController.addListener(_onChecklistChanged);
  }

  @override
  void dispose() {
    titleController.removeListener(_onChecklistChanged);
    subtitleController.removeListener(_onChecklistChanged);
    contentController.removeListener(_onChecklistChanged);
    titleController.dispose();
    subtitleController.dispose();
    contentController.dispose();
    super.dispose();
  }

  /// Leaves the editor. Falls back to the front page when opened directly
  /// (e.g. after a browser refresh) and there is nothing to pop back to.
  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _onChecklistChanged() {
    if (mounted) setState(() {});
  }

  Future<void> pickImages() async {
    final pickedImages = await picker.pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (!mounted || pickedImages.isEmpty) return;

    final images = pickedImages;

    final imageBytes = await Future.wait(
      images.map((image) => image.readAsBytes()),
    );
    if (!mounted) return;

    final acceptedImages = <XFile>[];
    final acceptedImageBytes = <Uint8List>[];
    var skippedLargeImage = false;
    for (var index = 0; index < images.length; index++) {
      if (imageBytes[index].length > kMaxImageBytes) {
        skippedLargeImage = true;
      } else {
        acceptedImages.add(images[index]);
        acceptedImageBytes.add(imageBytes[index]);
      }
    }

    if (skippedLargeImage) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That image is too large (max 5 MB).')),
      );
    }

    setState(() {
      selectedImages = [...selectedImages, ...acceptedImages];
      selectedImageBytes = [...selectedImageBytes, ...acceptedImageBytes];
    });
  }

  void _removeSelectedImages() {
    setState(() {
      selectedImages = [];
      selectedImageBytes = [];
    });
  }

  Future<List<String>> uploadImages() async {
    List<String> imageUrls = [];

    for (final image in selectedImages) {
      // Storage keys dislike spaces and symbols; keep the name URL-safe.
      final safeName = image.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_$safeName';

      await Supabase.instance.client.storage
          .from('post-images')
          .uploadBinary(fileName, await image.readAsBytes());

      final imageUrl = Supabase.instance.client.storage
          .from('post-images')
          .getPublicUrl(fileName);

      imageUrls.add(imageUrl);
    }

    return imageUrls;
  }

  Future<void> _savePost() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      isSaving = true;
    });

    var shouldPop = false;
    try {
      List<String> imageUrls = [];
      if (selectedImages.isNotEmpty) {
        imageUrls = await uploadImages();
        if (!mounted) return;
      }

      final postProvider = context.read<PostProvider>();
      if (widget.id == null) {
        await postProvider.createPost(
          title: titleController.text,
          subtitle: subtitleController.text,
          content: contentController.text,
          imageUrls: imageUrls,
          category: selectedCategory,
          allowReactions: allowReactions,
          isPinned: isPinned,
        );
        if (!mounted) return;
      } else {
        await postProvider.updatePost(
          id: widget.id!,
          title: titleController.text,
          subtitle: subtitleController.text,
          content: contentController.text,
          category: selectedCategory,
          allowReactions: allowReactions,
          isPinned: isPinned == widget.isPinned ? null : isPinned,
          addImageUrls: imageUrls,
          removeImageIds: removedImageIds,
        );
        if (!mounted) return;
      }

      messenger.showSnackBar(const SnackBar(content: Text('Story saved.')));
      shouldPop = true;
    } catch (error, stackTrace) {
      debugPrint('Could not save story: $error\n$stackTrace');
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save your story. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }

    if (shouldPop && mounted) {
      _leave();
    }
  }

  void _showPreview() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.88;
        return Dialog(
          backgroundColor: context.t.surface,
          shape: context.t.isNotebook
              ? RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(context.t.radiusFeatured),
                )
              : null,
          clipBehavior: Clip.antiAlias,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 900, maxHeight: maxHeight),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.t.isNotebook
                              ? 'Story preview'
                              : 'STORY PREVIEW',
                          style: context.t.headline,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        style: TextButton.styleFrom(
                          foregroundColor: context.t.ink,
                        ),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
                Divider(
                  height: 1,
                  color: context.t.isNotebook
                      ? context.t.hairline
                      : context.t.ink,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StoryPreview(
                          title: titleController.text,
                          subtitle: subtitleController.text,
                          content: contentController.text,
                          category: selectedCategory,
                          imageUrls: [
                            for (final img in existingImages)
                              img['url'] as String,
                            for (final bytes in selectedImageBytes)
                              Uri.dataFromBytes(
                                bytes,
                                mimeType: 'image/jpeg',
                              ).toString(),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final compactHeader = MediaQuery.sizeOf(context).width < 560;

    return Scaffold(
      backgroundColor: context.t.background,
      appBar: _buildTopBar(compactHeader),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: context.t.isNotebook ? 1344 : 1100,
            ),
            child: Padding(
              padding: EdgeInsets.all(
                context.t.isNotebook && !compactHeader ? 40 : 24,
              ),
              child: Form(
                key: _formKey,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 900) {
                      if (context.t.isNotebook) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildEditor()),
                            const SizedBox(width: 40),
                            SizedBox(
                              width: 360,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildSettings(),
                                  const SizedBox(height: 20),
                                  _buildMiniPreview(),
                                ],
                              ),
                            ),
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 65, child: _buildEditor()),
                          const SizedBox(width: 24),
                          Expanded(flex: 35, child: _buildSettings()),
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildEditor(),
                        const SizedBox(height: 24),
                        _buildSettings(),
                        if (context.t.isNotebook) ...[
                          const SizedBox(height: 20),
                          _buildMiniPreview(),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildNotebookTopBar(bool compact) {
    final t = context.t;
    final isNew = widget.id == null;

    final back = TextButton.icon(
      onPressed: _leave,
      icon: const Icon(Icons.chevron_left, size: 22),
      label: const Text('Stories'),
      style: TextButton.styleFrom(
        foregroundColor: t.muted,
        minimumSize: const Size(44, 44),
        textStyle: t.caption.copyWith(fontWeight: FontWeight.w500),
      ),
    );
    final title = Text(
      isNew ? 'New story' : 'Edit story',
      style: t.button.copyWith(fontSize: 15),
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BugleButton(
          label: 'Preview',
          variant: BugleButtonVariant.secondary,
          onPressed: _showPreview,
        ),
        const SizedBox(width: 10),
        BugleButton(
          label: isNew ? 'Publish' : 'Save changes',
          isLoading: isSaving,
          onPressed: isSaving ? null : _savePost,
        ),
      ],
    );

    return PreferredSize(
      preferredSize: Size.fromHeight(compact ? 120 : 72),
      child: Container(
        decoration: BoxDecoration(
          color: t.surface,
          border: Border(bottom: BorderSide(color: t.hairline)),
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1440),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 48),
                child: compact
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [back, const SizedBox(width: 8), title],
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: actions,
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          back,
                          const SizedBox(width: 16),
                          title,
                          const Spacer(),
                          actions,
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildTopBar(bool compact) {
    if (context.t.isNotebook) return _buildNotebookTopBar(compact);
    final height = compact ? 112.0 : 76.0;
    final actionLabel = widget.id == null ? 'Publish' : 'Save changes';
    final sectionLabel = widget.id == null ? 'WRITE A STORY' : 'EDIT STORY';

    Widget publishButton() => BugleButton(
      label: actionLabel,
      isLoading: isSaving,
      onPressed: isSaving ? null : _savePost,
    );

    return PreferredSize(
      preferredSize: Size.fromHeight(height),
      child: Container(
        decoration: BoxDecoration(
          color: context.t.surface,
          border: Border(bottom: BorderSide(color: context.t.ink, width: 3)),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRect(
                child: CustomPaint(
                  painter: WebPainter(
                    color: context.t.ink.withValues(alpha: 0.07),
                  ),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: compact
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                _backButton(),
                                const Spacer(),
                                BugleEyebrow(sectionLabel),
                              ],
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: publishButton(),
                            ),
                          ],
                        )
                      : Row(
                          children: [
                            _backButton(),
                            const SizedBox(width: 12),
                            BugleEyebrow(sectionLabel),
                            const Spacer(),
                            publishButton(),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backButton() {
    return TextButton(
      onPressed: () => _leave(),
      style: TextButton.styleFrom(foregroundColor: context.t.ink),
      child: const Text('← Back to the edition'),
    );
  }

  Widget _buildEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BugleTextField(
          controller: titleController,
          label: 'TITLE',
          hint: 'Add a clear title',
          inputStyle: context.t.isNotebook
              ? context.t.headline.copyWith(height: 1.25)
              : null,
          textInputAction: TextInputAction.next,
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Add a clear title'
              : null,
        ),
        const SizedBox(height: 20),
        BugleTextField(
          controller: subtitleController,
          label: 'SUBTITLE',
          hint: 'A small sentence with a surprisingly big story.',
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 20),
        _buildFormatBar(),
        BugleTextField(
          controller: contentController,
          label: context.t.isNotebook ? 'STORY' : 'BODY',
          hint: context.t.isNotebook
              ? 'Start writing...'
              : 'Every city has a story...',
          inputStyle: context.t.isNotebook
              ? context.t.bodyLarge.copyWith(fontSize: 18)
              : null,
          minLines: 12,
          maxLines: 100,
          validator: (value) =>
              value == null || value.trim().isEmpty ? 'Write your story' : null,
        ),
        const SizedBox(height: 28),
        _buildCoverImageBlock(),
      ],
    );
  }

  /// Two small buttons that add the `## ` (sub-heading) or `> ` (quote)
  /// marker to the line the cursor is on. Tapping again removes it.
  Widget _buildFormatBar() {
    final t = context.t;
    Widget button(String label, IconData icon, String marker) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: OutlinedButton.icon(
        onPressed: () => _toggleLineMarker(marker),
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: t.ink,
          side: BorderSide(color: t.isNotebook ? t.hairline : t.ink),
          shape: t.isNotebook
              ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))
              : const RoundedRectangleBorder(),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 6,
        children: [
          button('Sub-heading', Icons.title, '## '),
          button('Quote', Icons.format_quote, '> '),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: OutlinedButton.icon(
              onPressed: _insertPhotoMarker,
              icon: const Icon(Icons.image_outlined, size: 18),
              label: const Text('Photo here'),
              style: OutlinedButton.styleFrom(
                foregroundColor: t.ink,
                side: BorderSide(color: t.isNotebook ? t.hairline : t.ink),
                shape: t.isNotebook
                    ? RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      )
                    : const RoundedRectangleBorder(),
              ),
            ),
          ),
          Text('Put the cursor on a line, then tap.', style: t.caption),
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Photos place themselves. To choose: [photo 2] puts photo 2 '
                'there, [photo 2 side] sets it beside the next paragraph, and '
                '[photos] makes a grid of the rest. Works in both themes; in '
                'the Bugle, photo 1 leads at the top unless you place it.',
                style: t.caption,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Puts a `[photo N]` line at the cursor, numbering photos in turn.
  void _insertPhotoMarker() {
    final text = contentController.text;
    final sel = contentController.selection;
    final at = (sel.isValid ? sel.start : text.length).clamp(0, text.length);
    final used = RegExp(
      r'\[\s*photo\s*\d+',
      caseSensitive: false,
    ).allMatches(text).length;
    final total = existingImages.length + selectedImageBytes.length;
    final marker = '[photo ${total == 0 ? 1 : used % total + 1}]';
    final before = text.substring(0, at);
    final after = text.substring(at);
    final lead = before.isEmpty || before.endsWith('\n') ? '' : '\n';
    final trail = after.startsWith('\n') ? '' : '\n';
    final inserted = '$before$lead$marker';
    contentController.value = TextEditingValue(
      text: '$inserted$trail$after',
      selection: TextSelection.collapsed(offset: inserted.length),
    );
  }

  void _toggleLineMarker(String marker) {
    final text = contentController.text;
    final sel = contentController.selection;
    final at = (sel.isValid ? sel.start : text.length).clamp(0, text.length);
    final start = at == 0 ? 0 : text.lastIndexOf('\n', at - 1) + 1;
    final rest = text.substring(start);
    final hasMarker = rest.startsWith(marker);
    final next = hasMarker
        ? text.replaceRange(start, start + marker.length, '')
        : text.replaceRange(start, start, marker);
    final delta = hasMarker ? -marker.length : marker.length;
    final caret = (at + delta).clamp(0, next.length);
    contentController.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: caret),
    );
  }

  Widget _buildCoverImageBlock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BugleEyebrow('COVER IMAGE'),
        const SizedBox(height: 4),
        Text(
          'Add as many photos as you like, resized automatically.',
          style: context.t.caption,
        ),
        const SizedBox(height: 12),
        if (widget.id != null)
          _buildEditImages()
        else if (selectedImageBytes.isEmpty)
          _buildEmptyCover()
        else
          _buildSelectedCover(),
      ],
    );
  }

  /// Frame around a cover picture: hard shadow in Bugle, soft card in Notebook.
  Widget _coverFrame(Widget child) {
    final t = context.t;
    if (t.isNotebook) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: t.cardShadow,
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(16), child: child),
      );
    }
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: t.ink, width: 2),
        boxShadow: [BoxShadow(color: t.ink, offset: const Offset(4, 4))],
      ),
      child: child,
    );
  }

  BoxDecoration _plainBox() {
    final t = context.t;
    return t.isNotebook
        ? BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: t.fieldBorder, width: 2),
          )
        : BoxDecoration(
            color: t.surface,
            border: Border.all(color: t.ink, width: 2),
          );
  }

  Widget _buildEmptyCover() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _plainBox(),
      child: Column(
        children: [
          Icon(Icons.image_outlined, size: 40, color: context.t.ink),
          const SizedBox(height: 12),
          BugleButton(
            label: 'Choose a cover image',
            variant: BugleButtonVariant.secondary,
            icon: Icons.add_photo_alternate_outlined,
            onPressed: pickImages,
          ),
        ],
      ),
    );
  }

  /// Makes the photo at [index] the cover: it is shown first on the story
  /// and in the feed. The other photos keep their order.
  void _makeCover(int index) {
    if (index <= 0 || index >= selectedImages.length) return;
    _remapPhotoLines((n) => afterMovingToFront(n, index + 1));
    setState(() {
      selectedImages = [
        selectedImages[index],
        ...selectedImages.sublist(0, index),
        ...selectedImages.sublist(index + 1),
      ];
      selectedImageBytes = [
        selectedImageBytes[index],
        ...selectedImageBytes.sublist(0, index),
        ...selectedImageBytes.sublist(index + 1),
      ];
    });
  }

  /// Keeps `[photo N]` lines in the story pointing at the same pictures.
  void _remapPhotoLines(int? Function(int) map) {
    final before = contentController.text;
    final after = remapPhotoMarkers(before, map);
    if (after != before) contentController.text = after;
  }

  void _dropPhotoMarker(int removed) =>
      _remapPhotoLines((n) => afterRemoving(n, removed));

  /// The photo's number, as used by `[photo N]` lines in the story.
  Widget _photoNumber(int number) => Align(
    alignment: Alignment.topLeft,
    child: ExcludeSemantics(
      child: Container(
        margin: const EdgeInsets.all(4),
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.72),
          shape: BoxShape.circle,
        ),
        child: Text(
          '$number',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
      ),
    ),
  );

  Widget _buildSelectedCover() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _coverFrame(
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.memory(selectedImageBytes.first, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              '${selectedImageBytes.length} image${selectedImageBytes.length == 1 ? '' : 's'} selected',
              style: context.t.caption,
            ),
            BugleButton(
              label: 'Change image',
              variant: BugleButtonVariant.text,
              onPressed: pickImages,
            ),
            BugleButton(
              label: 'Remove',
              variant: BugleButtonVariant.text,
              onPressed: _removeSelectedImages,
            ),
          ],
        ),
        if (selectedImageBytes.length > 1) ...[
          const SizedBox(height: 12),
          Text(
            'Tap a photo to make it the cover (shown first).',
            style: context.t.caption,
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: selectedImageBytes.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final isCover = index == 0;
                final nb = context.t.isNotebook;
                return Semantics(
                  button: true,
                  selected: isCover,
                  label: isCover
                      ? 'Photo ${index + 1}, current cover'
                      : 'Photo ${index + 1}, make it the cover',
                  child: InkWell(
                    onTap: isCover ? null : () => _makeCover(index),
                    borderRadius: BorderRadius.circular(nb ? 12 : 0),
                    child: Container(
                      width: 84,
                      height: 84,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(nb ? 12 : 0),
                        border: Border.all(
                          color: isCover
                              ? (nb ? context.t.accent : context.t.link)
                              : (nb ? context.t.hairline : context.t.ink),
                          width: isCover ? 3 : 1.5,
                        ),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(
                            selectedImageBytes[index],
                            fit: BoxFit.cover,
                          ),
                          _photoNumber(index + 1),
                          if (isCover)
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                color: nb ? context.t.accent : context.t.link,
                                child: const Text(
                                  'COVER',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  /// Photos when editing a story: the ones already saved, plus any new
  /// ones. The first is the cover; remove it to promote the next one.
  Widget _buildEditImages() {
    final t = context.t;
    final nb = t.isNotebook;
    final total = existingImages.length + selectedImageBytes.length;

    Widget thumb({
      required Widget image,
      required int number,
      required bool isCover,
      required String label,
      required VoidCallback onRemove,
    }) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 96,
            height: 96,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(nb ? 12 : 0),
              border: Border.all(
                color: isCover
                    ? (nb ? t.accent : t.link)
                    : (nb ? t.hairline : t.ink),
                width: isCover ? 3 : 1.5,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                image,
                _photoNumber(number),
                if (isCover)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      color: nb ? t.accent : t.link,
                      child: const Text(
                        'COVER',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            top: -6,
            right: -6,
            child: Semantics(
              button: true,
              label: label,
              excludeSemantics: true,
              child: InkWell(
                onTap: onRemove,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: t.ink,
                    shape: BoxShape.circle,
                    border: Border.all(color: t.surface, width: 2),
                  ),
                  child: const Icon(Icons.close, size: 16, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      );
    }

    var position = 0;
    final tiles = <Widget>[
      for (final img in existingImages)
        thumb(
          image: Image.network(img['url'] as String, fit: BoxFit.cover),
          number: position + 1,
          isCover: position++ == 0,
          label: 'Remove photo $position',
          onRemove: () => setState(() {
            _dropPhotoMarker(existingImages.indexOf(img) + 1);
            existingImages.remove(img);
            removedImageIds.add(img['id'] as int);
          }),
        ),
      for (var i = 0; i < selectedImageBytes.length; i++)
        thumb(
          image: Image.memory(selectedImageBytes[i], fit: BoxFit.cover),
          number: position + 1,
          isCover: position++ == 0,
          label: 'Remove new photo ${i + 1}',
          onRemove: () => setState(() {
            _dropPhotoMarker(existingImages.length + i + 1);
            selectedImages.removeAt(i);
            selectedImageBytes.removeAt(i);
          }),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (tiles.isEmpty)
          _buildEmptyCover()
        else ...[
          Wrap(spacing: 14, runSpacing: 14, children: tiles),
          const SizedBox(height: 12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                '$total ${total == 1 ? 'photo' : 'photos'}. The first one is the cover.',
                style: t.caption,
              ),
              BugleButton(
                label: 'Add photos',
                variant: BugleButtonVariant.text,
                onPressed: pickImages,
              ),
            ],
          ),
        ],
      ],
    );
  }

  int get _wordCount => contentController.text
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .length;

  /// Small live preview of how the story will look in the feed (Notebook).
  Widget _buildMiniPreview() {
    final t = context.t;
    final title = titleController.text.trim();
    final subtitle = subtitleController.text.trim();
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(t.radiusCard),
        border: Border.all(color: t.hairline),
        boxShadow: t.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PREVIEW',
            style: t.eyebrow.copyWith(
              color: t.muted,
              fontSize: 13,
              letterSpacing: 0.06 * 13,
            ),
          ),
          const SizedBox(height: 8),
          if (selectedCategory != null)
            Text(
              displayCategories(selectedCategory)!.toUpperCase(),
              style: t.eyebrow,
            ),
          const SizedBox(height: 6),
          Text(
            title.isEmpty ? 'Your title appears here' : title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: t.headline.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: title.isEmpty ? t.muted : t.ink,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              subtitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: t.body.copyWith(fontSize: 14, color: t.muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSettings() {
    final hasCover = existingImages.isNotEmpty || selectedImageBytes.isNotEmpty;

    final nb = context.t.isNotebook;
    return Container(
      padding: EdgeInsets.all(nb ? 22 : 20),
      decoration: nb
          ? BoxDecoration(
              color: context.t.surface,
              borderRadius: BorderRadius.circular(context.t.radiusCard),
              border: Border.all(color: context.t.hairline),
              boxShadow: context.t.cardShadow,
            )
          : BoxDecoration(
              color: context.t.surface,
              border: Border.all(color: context.t.ink, width: 2),
              boxShadow: [
                BoxShadow(color: context.t.ink, offset: Offset(4, 4)),
              ],
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!nb) ...[
            const BugleEyebrow('STORY SETTINGS'),
            const SizedBox(height: 12),
            const BugleWebDivider(),
            const SizedBox(height: 16),
          ],
          Text(
            'CATEGORIES',
            style: nb
                ? context.t.eyebrow.copyWith(
                    color: context.t.muted,
                    fontSize: 13,
                    letterSpacing: 0.06 * 13,
                  )
                : context.t.eyebrow.copyWith(color: context.t.ink),
          ),
          const SizedBox(height: 8),
          CategoryPicker(
            selected: selectedCategory,
            onChanged: (value) => setState(() => selectedCategory = value),
          ),
          const SizedBox(height: 12),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: isPinned,
              activeThumbColor: nb ? context.t.accent : context.t.link,
              onChanged: (value) => setState(() => isPinned = value),
              title: Text(
                'Pin to the top of the home page',
                style: context.t.body.copyWith(fontSize: 14),
              ),
              subtitle: Text(
                'Only one story can be pinned.',
                style: context.t.caption,
              ),
            ),
          ),
          const SizedBox(height: 16),
          BuglePublishChecklist(
            hasTitle: titleController.text.trim().isNotEmpty,
            hasCoverImage: hasCover,
            hasStory: contentController.text.trim().isNotEmpty,
            hasSubtitle: subtitleController.text.trim().isNotEmpty,
            hasCategory: selectedCategory != null,
            hasLongStory: _wordCount >= 150,
          ),
          if (!nb) ...[
            const SizedBox(height: 20),
            BugleButton(
              label: 'Preview your story',
              variant: BugleButtonVariant.secondary,
              onPressed: _showPreview,
            ),
            const SizedBox(height: 16),
            Text(
              'Your perspective matters. Make it a good read.',
              style: context.t.caption,
            ),
          ],
        ],
      ),
    );
  }
}
