import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:Agricircle/utils/colors.dart';
import 'package:provider/provider.dart';
import 'package:Agricircle/providers/user_provider.dart';
import 'package:Agricircle/models/user.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  _NotificationsScreenState createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  void showNotificationPopup(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("New Notification"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final User user = Provider.of<UserProvider>(context).getUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Notifications"),
        backgroundColor: mobileBackgroundColor,
      ),
      body: StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('receiverId', isEqualTo: user.uid)
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No notifications yet"));
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var notification = snapshot.data!.docs[index].data();
              String message = notification['message'];
              String type = notification['type'];

              // Show popup for the latest notification
              if (index == 0) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  showNotificationPopup(message);
                });
              }

              return ListTile(
                leading: Icon(
                  type == "like"
                      ? Icons.favorite
                      : type == "comment"
                      ? Icons.comment
                      : Icons.notifications,
                  color: type == "like" ? Colors.red : Colors.blue,
                ),
                title: Text(message, style: const TextStyle(color: Colors.white)),
                subtitle: Text(
                  notification['timestamp'] != null
                      ? DateTime.fromMillisecondsSinceEpoch(
                      notification['timestamp'].millisecondsSinceEpoch)
                      .toString()
                      : "Just now",
                  style: const TextStyle(color: Colors.grey),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
