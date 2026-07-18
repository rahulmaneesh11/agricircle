import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:Agricircle/utils/colors.dart';
import 'package:Agricircle/utils/global_variable.dart';
import 'package:Agricircle/widgets/post_card.dart';
import 'package:Agricircle/resources/firestore_methods.dart';
import 'package:Agricircle/screens/comments_screen.dart';
import 'package:Agricircle/widgets/like_animation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:Agricircle/screens/chat_screen.dart';
import 'package:Agricircle/screens/profile_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({Key? key}) : super(key: key);

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
  final ScrollController _scrollController = ScrollController();
  List<DocumentSnapshot> _posts = [];
  bool _isLoading = false;
  bool _hasMore = true;
  DocumentSnapshot? _lastPost;

  @override
  void initState() {
    super.initState();
    _loadPosts();
    _scrollController.addListener(_onScroll);
  }

  Future<void> _loadPosts() async {
    if (!_hasMore || _isLoading) return;

    setState(() => _isLoading = true);

    Query query = FirebaseFirestore.instance
        .collection('posts')
        .orderBy('datePublished', descending: true)
        .limit(10);

    if (_lastPost != null) {
      query = query.startAfterDocument(_lastPost!);
    }

    QuerySnapshot snapshot = await query.get();
    if (snapshot.docs.isNotEmpty) {
      setState(() {
        _posts.addAll(snapshot.docs);
        _lastPost = snapshot.docs.last;
      });
    } else {
      setState(() => _hasMore = false);
    }

    setState(() => _isLoading = false);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      _loadPosts();
    }
  }

  void _navigateToCommentsScreen(BuildContext context, String postId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: CommentsScreen(postId: postId, scrollController: scrollController),
        ),
      ),
    );
  }

  void _reportPost(String postId) async {
    await FirebaseFirestore.instance.collection('reports').add({
      'postId': postId,
      'reportedBy': currentUserId,
      'timestamp': FieldValue.serverTimestamp(),
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Post reported successfully!")),
    );
  }

  void _deletePost(String postId) async {
    await FireStoreMethods().deletePost(postId);
    setState(() {
      _posts.removeWhere((post) => post.id == postId);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Post deleted successfully!")),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: width > webScreenSize ? webBackgroundColor : mobileBackgroundColor,
      appBar: width > webScreenSize
          ? null
          : AppBar(
        backgroundColor: mobileBackgroundColor,
        centerTitle: false,
        title: Image.asset(
          'assets/Agri_id2.jpeg',
          height: 32,
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _posts.clear();
            _lastPost = null;
            _hasMore = true;
          });
          _loadPosts();
        },
        child: ListView.builder(
          controller: _scrollController,
          itemCount: _posts.length + 1,
          itemBuilder: (ctx, index) {
            if (index == _posts.length) {
              return _isLoading ? const Center(child: CircularProgressIndicator()) : const SizedBox.shrink();
            }

            var postData = _posts[index].data() as Map<String, dynamic>;
            String postId = _posts[index].id;

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProfileScreen(uid: postData['uid']),
                        ),
                      );
                    },
                    child: PostCard(
                      snap: postData,
                      showUserDetails: true,
                      showLikes: false,
                      showCaption: true,
                      showPostTime: true,
                    ),
                  ),
                  Row(
                    children: [
                      LikeAnimation(
                        isAnimating: postData['likes'].contains(currentUserId),
                        smallLike: true,
                        child: IconButton(
                          icon: Icon(
                            postData['likes'].contains(currentUserId) ? Icons.favorite : Icons.favorite_border,
                            color: postData['likes'].contains(currentUserId) ? Colors.red : Colors.grey,
                          ),
                          onPressed: () => FireStoreMethods().likePost(postId, currentUserId),
                        ),
                      ),
                      Text("${postData['likes'].length} likes"),
                      IconButton(
                        icon: const Icon(Icons.comment, color: Colors.grey),
                        onPressed: () => _navigateToCommentsScreen(context, postId),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'report') {
                            _reportPost(postId);
                          } else if (value == 'delete' && postData['uid'] == currentUserId) {
                            _deletePost(postId);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(value: 'report', child: Text('Report Post')),
                          if (postData['uid'] == currentUserId)
                            const PopupMenuItem(value: 'delete', child: Text('Delete Post')),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
