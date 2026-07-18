import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:Agricircle/models/user.dart';
import 'package:Agricircle/providers/user_provider.dart';
import 'package:Agricircle/resources/firestore_methods.dart';
import 'package:Agricircle/utils/colors.dart';
import 'package:Agricircle/utils/utils.dart';
import 'package:Agricircle/widgets/comment_card.dart';
import 'package:provider/provider.dart';

class CommentsScreen extends StatefulWidget {
  final String postId;
  final ScrollController? scrollController;

  const CommentsScreen({Key? key, required this.postId, this.scrollController}) : super(key: key);

  @override
  _CommentsScreenState createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  final TextEditingController commentEditingController = TextEditingController();
  String? replyingTo; // Stores the comment ID being replied to
  String? replyingToUsername; // Stores the username being replied to

  void postComment(String uid, String name, String profilePic) async {
    try {
      String res;
      if (replyingTo == null) {
        // Posting a normal comment
        res = await FireStoreMethods().postComment(
          widget.postId,
          commentEditingController.text,
          uid,
          name,
          profilePic,
        );
      } else {
        // Posting a reply to a specific comment
        res = await FireStoreMethods().postReply(
          widget.postId,
          replyingTo!,
          commentEditingController.text,
          uid,
          name,
          profilePic,
        );
      }

      if (res != 'success') {
        if (context.mounted) showSnackBar(context, res);
      }

      setState(() {
        commentEditingController.text = "";
        replyingTo = null;
        replyingToUsername = null;
      });
    } catch (err) {
      showSnackBar(context, err.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final User user = Provider.of<UserProvider>(context).getUser;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Stack(
          children: [
            Container(color: Colors.black.withOpacity(0.5)),
            DraggableScrollableSheet(
              initialChildSize: 0.9,
              minChildSize: 0.6,
              maxChildSize: 1.0,
              builder: (context, scrollController) {
                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  clipBehavior: Clip.none,
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 5,
                        margin: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.grey[400],
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      Expanded(
                        child: StreamBuilder(
                          stream: FirebaseFirestore.instance
                              .collection('posts')
                              .doc(widget.postId)
                              .collection('comments')
                              .orderBy('datePublished', descending: true)
                              .snapshots(),
                          builder: (context, AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            return ListView.builder(
                              controller: scrollController,
                              physics: const BouncingScrollPhysics(),
                              itemCount: snapshot.data!.docs.length,
                              itemBuilder: (ctx, index) {
                                final comment = snapshot.data!.docs[index];
                                return Column(
                                  children: [
                                    CommentCard(
                                      snap: comment,
                                      onReply: (String commentId, String name, String profilePic) {
                                        setState(() {
                                          replyingTo = commentId;
                                          replyingToUsername = name;
                                          commentEditingController.text = "@$name ";
                                        });
                                      },
                                    ),
                                    // Stream for replies to this comment
                                    StreamBuilder(
                                      stream: FirebaseFirestore.instance
                                          .collection('posts')
                                          .doc(widget.postId)
                                          .collection('comments')
                                          .doc(comment.id)
                                          .collection('replies')
                                          .orderBy('datePublished', descending: false)
                                          .snapshots(),
                                      builder: (context, AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> replySnapshot) {
                                        if (replySnapshot.connectionState == ConnectionState.waiting) {
                                          return const SizedBox.shrink();
                                        }

                                        if (replySnapshot.data!.docs.isEmpty) {
                                          return const SizedBox.shrink();
                                        }

                                        return Padding(
                                          padding: const EdgeInsets.only(left: 40.0),
                                          child: ListView.builder(
                                            shrinkWrap: true,
                                            physics: const NeverScrollableScrollPhysics(),
                                            itemCount: replySnapshot.data!.docs.length,
                                            itemBuilder: (ctx, replyIndex) {
                                              return CommentCard(
                                                snap: replySnapshot.data!.docs[replyIndex],
                                                isReply: true,
                                                onReply: (String commentId, String name, String profilePic) {
                                                  setState(() {
                                                    replyingTo = commentId;
                                                    replyingToUsername = name;
                                                    commentEditingController.text = "@$name ";
                                                  });
                                                },
                                              );
                                            },
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ),
                      SafeArea(
                        child: Container(
                          height: kToolbarHeight,
                          margin: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
                          padding: const EdgeInsets.only(left: 16, right: 8),
                          color: Colors.black,
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundImage: NetworkImage(user.photoUrl),
                                radius: 18,
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 16, right: 8),
                                  child: TextField(
                                    controller: commentEditingController,
                                    decoration: InputDecoration(
                                      hintText: replyingTo == null
                                          ? 'Comment as ${user.username}'
                                          : 'Replying to $replyingToUsername...',
                                      hintStyle: TextStyle(color: Colors.grey),
                                      border: InputBorder.none,
                                    ),
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => postComment(user.uid, user.username, user.photoUrl),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                                  child: const Text('Post', style: TextStyle(color: Colors.blue)),
                                ),
                              )
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}