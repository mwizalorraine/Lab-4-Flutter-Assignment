import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/post_widgets.dart';
import 'post_details_screen.dart';
import 'post_form_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final ApiService _api = ApiService();
  late Future<List<Post>> _postsFuture;
  List<Post> _posts = [];
  List<Post> _filteredPosts = [];
  bool _isLoaded = false;
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  late AnimationController _fabAnimController;

  @override
  void initState() {
    super.initState();
    _fabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fetchPosts();
  }

  void _fetchPosts() {
    setState(() {
      _isLoaded = false;
      _postsFuture = _api.getPosts().then((posts) {
        setState(() {
          _posts = posts;
          _filteredPosts = posts;
          _isLoaded = true;
          _fabAnimController.forward();
        });
        return posts;
      });
    });
  }

  void _filterPosts(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredPosts = _posts;
      } else {
        _filteredPosts = _posts
            .where((p) =>
                p.title.toLowerCase().contains(query.toLowerCase()) ||
                p.body.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  void _deletePost(Post post) async {
    final confirm = await _showDeleteDialog(post);
    if (!confirm) return;

    try {
      await _api.deletePost(post.id);
      setState(() {
        _posts.removeWhere((p) => p.id == post.id);
        _filteredPosts.removeWhere((p) => p.id == post.id);
      });
      _showSnackbar('Post deleted successfully', isError: false);
    } catch (e) {
      _showSnackbar(e.toString());
    }
  }

  Future<bool> _showDeleteDialog(Post post) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => Dialog(
            backgroundColor: AppTheme.card,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppTheme.danger.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.delete_outline_rounded,
                        color: AppTheme.danger, size: 28),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Delete Post?',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Are you sure you want to delete "${post.title}"? This action cannot be undone.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(ctx, false),
                          child: Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppTheme.border,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(
                              child: Text('Cancel',
                                  style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(ctx, true),
                          child: Container(
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppTheme.danger,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(
                              child: Text('Delete',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ) ??
        false;
  }

  void _showSnackbar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: isError ? AppTheme.danger : AppTheme.success,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message,
                  style: TextStyle(
                      color: isError ? AppTheme.danger : AppTheme.success)),
            ),
          ],
        ),
        backgroundColor: isError
            ? AppTheme.danger.withValues(alpha: 0.1)
            : AppTheme.success.withValues(alpha: 0.1),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _navigateToCreate() async {
    final newPost = await Navigator.push<Post>(
      context,
      MaterialPageRoute(builder: (_) => const PostFormScreen()),
    );
    if (newPost != null) {
      setState(() {
        _posts.insert(0, newPost);
        _filteredPosts.insert(0, newPost);
      });
      _showSnackbar('Post created successfully!', isError: false);
    }
  }

  void _navigateToEdit(Post post) async {
    final updatedPost = await Navigator.push<Post>(
      context,
      MaterialPageRoute(builder: (_) => PostFormScreen(post: post)),
    );
    if (updatedPost != null) {
      setState(() {
        final index = _posts.indexWhere((p) => p.id == updatedPost.id);
        if (index != -1) _posts[index] = updatedPost;
        final fIndex =
            _filteredPosts.indexWhere((p) => p.id == updatedPost.id);
        if (fIndex != -1) _filteredPosts[fIndex] = updatedPost;
      });
      _showSnackbar('Post updated successfully!', isError: false);
    }
  }

  @override
  void dispose() {
    _fabAnimController.dispose();
    _searchController.dispose();
    _api.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            if (_isLoaded) _buildSearchBar(),
            _buildStatsRow(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      floatingActionButton: _isLoaded ? _buildFAB() : null,
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Posts Manager',
                style: Theme.of(context).textTheme.displayLarge,
              ),
              const SizedBox(height: 2),
              const Text(
                'Manage your media content',
                style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w400),
              ),
            ],
          ),
          const Spacer(),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppTheme.accent, AppTheme.accentLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.accent.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.auto_stories_rounded,
                color: Colors.white, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: TextField(
        controller: _searchController,
        onChanged: _filterPosts,
        style: const TextStyle(color: AppTheme.textPrimary),
        decoration: InputDecoration(
          hintText: 'Search posts...',
          prefixIcon:
              const Icon(Icons.search_rounded, color: AppTheme.textMuted),
          suffixIcon: _searchController.text.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    _filterPosts('');
                  },
                  child: const Icon(Icons.close_rounded,
                      color: AppTheme.textMuted, size: 18),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildStatsRow() {
    if (!_isLoaded) return const SizedBox(height: 16);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        children: [
          _StatChip(
            label: '${_posts.length} Total',
            icon: Icons.article_outlined,
            color: AppTheme.accent,
          ),
          const SizedBox(width: 10),
          _StatChip(
            label: '${_filteredPosts.length} Shown',
            icon: Icons.visibility_outlined,
            color: AppTheme.success,
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return FutureBuilder<List<Post>>(
      future: _postsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const PostShimmer();
        }

        if (snapshot.hasError) {
          return AppErrorWidget(
            message: snapshot.error.toString(),
            onRetry: _fetchPosts,
          );
        }

        if (_filteredPosts.isEmpty) {
          return EmptyState(
            title: _searchController.text.isNotEmpty
                ? 'No results found'
                : 'No posts yet',
            subtitle: _searchController.text.isNotEmpty
                ? 'Try a different search term'
                : 'Create your first post to get started',
          );
        }

        return AnimationLimiter(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            itemCount: _filteredPosts.length,
            itemBuilder: (context, index) {
              final post = _filteredPosts[index];
              return AnimationConfiguration.staggeredList(
                position: index,
                duration: const Duration(milliseconds: 450),
                child: SlideAnimation(
                  verticalOffset: 30,
                  child: FadeInAnimation(
                    child: PostCard(
                      post: post,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => PostDetailScreen(post: post)),
                      ),
                      onDelete: () => _deletePost(post),
                      onEdit: () => _navigateToEdit(post),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildFAB() {
    return ScaleTransition(
      scale: CurvedAnimation(
        parent: _fabAnimController,
        curve: Curves.elasticOut,
      ),
      child: GestureDetector(
        onTap: _navigateToCreate,
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.accent, AppTheme.accentLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppTheme.accent.withValues(alpha: 0.45),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child:
              const Icon(Icons.add_rounded, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _StatChip(
      {required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
                color: color, fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
