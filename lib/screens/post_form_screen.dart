import 'package:flutter/material.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/post_widgets.dart';

class PostFormScreen extends StatefulWidget {
  final Post? post; // null = create mode, non-null = edit mode

  const PostFormScreen({super.key, this.post});

  @override
  State<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends State<PostFormScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _bodyController;
  bool _isLoading = false;
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  final ApiService _api = ApiService();

  bool get _isEditing => widget.post != null;

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: widget.post?.title ?? '');
    _bodyController =
        TextEditingController(text: widget.post?.body ?? '');

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(
            CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _animController.dispose();
    _api.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      Post result;
      if (_isEditing) {
        result = await _api.updatePost(
          id: widget.post!.id,
          title: _titleController.text.trim(),
          body: _bodyController.text.trim(),
        );
        // JSONPlaceholder returns id=101 for creates; preserve original id for edit
        result = result.copyWith(id: widget.post!.id, userId: widget.post!.userId);
      } else {
        result = await _api.createPost(
          title: _titleController.text.trim(),
          body: _bodyController.text.trim(),
        );
      }
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        _showError(e.toString());
        setState(() => _isLoading = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: AppTheme.danger, size: 18),
            const SizedBox(width: 8),
            Expanded(
                child: Text(message,
                    style: const TextStyle(color: AppTheme.danger))),
          ],
        ),
        backgroundColor: AppTheme.danger.withOpacity(0.1),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            Expanded(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFormHeader(),
                          const SizedBox(height: 28),
                          _buildTitleField(),
                          const SizedBox(height: 16),
                          _buildBodyField(),
                          const SizedBox(height: 32),
                          GradientButton(
                            label: _isEditing ? 'Save Changes' : 'Create Post',
                            icon: _isEditing
                                ? Icons.save_outlined
                                : Icons.add_circle_outline_rounded,
                            onTap: _submit,
                            isLoading: _isLoading,
                          ),
                          const SizedBox(height: 16),
                          _buildCancelButton(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.border),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: AppTheme.textPrimary, size: 18),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            _isEditing ? 'Edit Post' : 'New Post',
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.accentGlow,
            AppTheme.accent.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppTheme.accent, AppTheme.accentLight]),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              _isEditing ? Icons.edit_outlined : Icons.add_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isEditing ? 'Editing Post #${widget.post!.id}' : 'Create New Post',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isEditing
                      ? 'Modify the title and content below'
                      : 'Fill in the details to publish a new post',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            children: [
              Icon(Icons.title_rounded, color: AppTheme.accent, size: 16),
              SizedBox(width: 6),
              Text(
                'Title',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(width: 4),
              Text('*', style: TextStyle(color: AppTheme.danger, fontSize: 14)),
            ],
          ),
        ),
        TextFormField(
          controller: _titleController,
          style: const TextStyle(color: AppTheme.textPrimary),
          maxLength: 120,
          decoration: const InputDecoration(
            hintText: 'Enter an engaging title...',
            counterStyle: TextStyle(color: AppTheme.textMuted),
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Title cannot be empty';
            if (v.trim().length < 5) return 'Title must be at least 5 characters';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildBodyField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Row(
            children: [
              Icon(Icons.article_outlined, color: AppTheme.accent, size: 16),
              SizedBox(width: 6),
              Text(
                'Content',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(width: 4),
              Text('*', style: TextStyle(color: AppTheme.danger, fontSize: 14)),
            ],
          ),
        ),
        TextFormField(
          controller: _bodyController,
          style: const TextStyle(color: AppTheme.textPrimary, height: 1.6),
          maxLines: 8,
          maxLength: 1000,
          decoration: const InputDecoration(
            hintText: 'Write your post content here...',
            alignLabelWithHint: true,
            counterStyle: TextStyle(color: AppTheme.textMuted),
          ),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Content cannot be empty';
            if (v.trim().length < 10) return 'Content must be at least 10 characters';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildCancelButton() {
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: const Center(
          child: Text(
            'Cancel',
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
