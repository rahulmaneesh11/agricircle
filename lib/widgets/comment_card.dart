import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:Agricircle/utils/utils.dart';

class CommentCard extends StatelessWidget {
  final DocumentSnapshot snap;
  final bool isReply;
  final Function(String, String, String) onReply;

  const CommentCard({
    Key? key,
    required this.snap,
    this.isReply = false,
    required this.onReply,
  }) : super(key: key);

  void reportComment(BuildContext context, String commentId, String reportedBy) async {
    bool confirmReport = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Report Comment"),
        content: const Text("Are you sure you want to report this comment?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Report", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmReport == true) {
      try {
        await FirebaseFirestore.instance.collection('comment_reports').add({
          'commentId': commentId,
          'reportedBy': reportedBy,
          'timestamp': FieldValue.serverTimestamp(),
        });

        showSnackBar(context, "Comment reported successfully.");
      } catch (e) {
        showSnackBar(context, "Failed to report comment.");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = snap.data() as Map<String, dynamic>;
    final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final bool isOwner = data['userId'] == currentUserId;

    return Container(
      padding: EdgeInsets.only(
        left: isReply ? 24.0 : 16.0,
        right: 16.0,
        top: 8.0,
        bottom: 8.0,
      ),
      decoration: BoxDecoration(
        color: isReply ? Colors.grey[900] : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundImage: NetworkImage(data['profilePic']),
                radius: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RichText(
                      text: TextSpan(
                        style: DefaultTextStyle.of(context).style,
                        children: [
                          TextSpan(
                            text: data['name'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          if (data.containsKey('replyingTo') && data['replyingTo'] != null)
                            TextSpan(
                              text: ' replying to ${data['replyingTo']}',
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 12,
                              ),
                            ),
                          TextSpan(
                            text: ' ${data['text']}',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat.yMMMd().format(data['datePublished'].toDate()),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'report') {
                    reportComment(context, snap.id, currentUserId);
                  }
                },
                itemBuilder: (context) => [
                  if (!isOwner) // Show only if user is NOT the comment owner
                    const PopupMenuItem(
                      value: 'report',
                      child: Text('Report Comment'),
                    ),
                ],
              ),
            ],
          ),
          if (!isReply) // Only show reply button on parent comments
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  onReply(
                    snap.id,
                    data['name'],
                    data['profilePic'],
                  );
                },
                child: const Text(
                  'Reply',
                  style: TextStyle(color: Colors.blue),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
