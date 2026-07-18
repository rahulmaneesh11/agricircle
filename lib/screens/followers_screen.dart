import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'profile_screen.dart'; // Import to navigate to user profiles

class FollowersScreen extends StatelessWidget {
  final String uid;
  const FollowersScreen({Key? key, required this.uid}) : super(key: key);

  Future<List<Map<String, dynamic>>> _fetchFollowers() async {
    var userSnap = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    List followers = userSnap.data()?['followers'] ?? [];

    List<Map<String, dynamic>> followerDetails = [];

    for (String followerId in followers) {
      var followerSnap = await FirebaseFirestore.instance.collection('users').doc(followerId).get();
      if (followerSnap.exists) {
        followerDetails.add({
          'uid': followerId,
          'username': followerSnap.data()?['username'] ?? 'Unknown',
          'photoUrl': followerSnap.data()?['photoUrl'] ?? '',
        });
      }
    }
    return followerDetails;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Followers")),
      body: FutureBuilder(
        future: _fetchFollowers(),
        builder: (context, AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No followers yet."));
          }

          return ListView.builder(
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              var follower = snapshot.data![index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: follower['photoUrl'].isNotEmpty
                      ? NetworkImage(follower['photoUrl'])
                      : const AssetImage("assets/default_avatar.png") as ImageProvider,
                ),
                title: Text(follower['username']),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ProfileScreen(uid: follower['uid']),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
