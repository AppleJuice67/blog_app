import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/story_categories.dart';
import '../constants/story_limits.dart';
import '../providers/post_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/bugle/bugle_button.dart';
import '../widgets/bugle/bugle_eyebrow.dart';
import '../widgets/bugle/bugle_publish_checklist.dart';
import '../widgets/bugle/bugle_story_preview.dart';
import '../widgets/bugle/bugle_text_field.dart';
import '../widgets/bugle/bugle_web_divider.dart';
import '../widgets/web_painter.dart';

class CreatePostScreen extends StatefulWidget {
  final int? id;
  final String? title;
  final String? subtitle;
  final String? content;
  final String? imageUrl;
  final String? category;
  final bool allowReactions;

  const CreatePostScreen({
    super.key,
    this.id,
    this.title,
    this.subtitle,
    this.content,
    this.imageUrl,
    this.category,
    this.allowReactions = true,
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

  @override
  void initState() {
    super.initState();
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
      limit: kMaxPostImages,
    );
    if (!mounted || pickedImages.isEmpty) return;

    final images = pickedImages.take(kMaxPostImages).toList();
    if (pickedImages.length > kMaxPostImages) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only the first 3 images were added.')),
      );
    }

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
      selectedImages = acceptedImages;
      selectedImageBytes = acceptedImageBytes;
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
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${image.name}';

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
          backgroundColor: AppColors.paper,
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
                          'STORY PREVIEW',
                          style: AppTextStyles.headline,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.ink,
                        ),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.ink),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (selectedCategory != null &&
                            selectedCategory!.isNotEmpty) ...[
                          BugleEyebrow(selectedCategory!.toUpperCase()),
                          const SizedBox(height: 12),
                        ],
                        BugleStoryPreview(
                          title: titleController.text,
                          subtitle: subtitleController.text,
                          content: contentController.text,
                          imageBytes: selectedImageBytes.isNotEmpty
                              ? selectedImageBytes.first
                              : null,
                          imageUrl: widget.imageUrl,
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
      backgroundColor: AppColors.newsprint,
      appBar: _buildTopBar(compactHeader),
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 900) {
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

  PreferredSizeWidget _buildTopBar(bool compact) {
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
        decoration: const BoxDecoration(
          color: AppColors.paper,
          border: Border(bottom: BorderSide(color: AppColors.ink, width: 3)),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ClipRect(
                child: CustomPaint(painter: WebPainter(color: Colors.black12)),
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
      style: TextButton.styleFrom(foregroundColor: AppColors.ink),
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
        BugleTextField(
          controller: contentController,
          label: 'BODY',
          hint: 'Every city has a story...',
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

  Widget _buildCoverImageBlock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BugleEyebrow('COVER IMAGE'),
        if (widget.id == null) ...[
          const SizedBox(height: 4),
          Text(
            'Up to 3 images, resized automatically.',
            style: AppTextStyles.caption,
          ),
        ],
        const SizedBox(height: 12),
        if (widget.id != null)
          _buildExistingCover()
        else if (selectedImageBytes.isEmpty)
          _buildEmptyCover()
        else
          _buildSelectedCover(),
      ],
    );
  }

  Widget _buildEmptyCover() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.ink, width: 2),
      ),
      child: Column(
        children: [
          const Icon(Icons.image_outlined, size: 40, color: AppColors.ink),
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

  Widget _buildSelectedCover() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.ink, width: 2),
            boxShadow: const [
              BoxShadow(color: AppColors.ink, offset: Offset(4, 4)),
            ],
          ),
          child: AspectRatio(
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
              style: AppTextStyles.caption,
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
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: selectedImageBytes.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) => Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.ink, width: 1.5),
                ),
                child: Image.memory(
                  selectedImageBytes[index],
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildExistingCover() {
    final imageUrl = widget.imageUrl;
    if (imageUrl == null || imageUrl.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.paper,
          border: Border.all(color: AppColors.ink, width: 2),
        ),
        child: Text(
          "Images can't be changed while editing yet.",
          style: AppTextStyles.caption,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.ink, width: 2),
            boxShadow: const [
              BoxShadow(color: AppColors.ink, offset: Offset(4, 4)),
            ],
          ),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.network(imageUrl, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          "Images can't be changed while editing yet.",
          style: AppTextStyles.caption,
        ),
      ],
    );
  }

  Widget _buildSettings() {
    final hasCover = widget.id != null
        ? (widget.imageUrl?.isNotEmpty ?? false)
        : selectedImageBytes.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.paper,
        border: Border.all(color: AppColors.ink, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, offset: Offset(4, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BugleEyebrow('STORY SETTINGS'),
          const SizedBox(height: 12),
          const BugleWebDivider(),
          const SizedBox(height: 16),
          Text(
            'CATEGORY',
            style: AppTextStyles.eyebrow.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            initialValue: selectedCategory,
            hint: const Text('No category'),
            decoration: const InputDecoration(
              filled: true,
              fillColor: AppColors.paper,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(6)),
                borderSide: BorderSide(color: AppColors.ink, width: 1.5),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(6)),
                borderSide: BorderSide(color: AppColors.ink, width: 1.5),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(6)),
                borderSide: BorderSide(color: AppColors.spideyBlue, width: 2),
              ),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('No category'),
              ),
              ...kStoryCategories.map(
                (category) => DropdownMenuItem<String?>(
                  value: category,
                  child: Text(category),
                ),
              ),
            ],
            onChanged: (category) {
              setState(() {
                selectedCategory = category;
              });
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ALLOW REACTIONS',
                      style: AppTextStyles.eyebrow.copyWith(
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      'Readers can react with Hero! or Menace!',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              Switch(
                value: allowReactions,
                activeThumbColor: AppColors.spideyBlue,
                onChanged: (value) {
                  setState(() {
                    allowReactions = value;
                  });
                },
              ),
              Text(allowReactions ? 'On' : 'Off'),
            ],
          ),
          const SizedBox(height: 16),
          BuglePublishChecklist(
            hasTitle: titleController.text.trim().isNotEmpty,
            hasCoverImage: hasCover,
            hasStory: contentController.text.trim().isNotEmpty,
          ),
          const SizedBox(height: 20),
          BugleButton(
            label: 'Preview your story',
            variant: BugleButtonVariant.secondary,
            onPressed: _showPreview,
          ),
          const SizedBox(height: 16),
          Text(
            'Your perspective matters. Make it a good read.',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}
