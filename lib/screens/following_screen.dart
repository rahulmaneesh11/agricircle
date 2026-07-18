import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'profile_screen.dart'; // Import to navigate to user profiles

class FollowingScreen extends StatelessWidget {
  final String uid;
  const FollowingScreen({Key? key, required this.uid}) : super(key: key);

  Future<List<Map<String, dynamic>>> _fetchFollowing() async {
    var userSnap = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    List following = userSnap.data()?['following'] ?? [];

    List<Map<String, dynamic>> followingDetails = [];

    for (String followingId in following) {
      var followingSnap = await FirebaseFirestore.instance.collection('users').doc(followingId).get();
      if (followingSnap.exists) {
        followingDetails.add({
          'uid': followingId,
          'username': followingSnap.data()?['username'] ?? 'Unknown',
          'photoUrl': followingSnap.data()?['photoUrl'] ?? '',
        });
      }
    }
    return followingDetails;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Following")),
      body: FutureBuilder(
        future: _fetchFollowing(),
        builder: (context, AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Not following anyone."));
          }

          return ListView.builder(
            itemCount: snapshot.data!.length,
            itemBuilder: (context, index) {
              var following = snapshot.data![index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: following['photoUrl'].isNotEmpty
                      ? NetworkImage(following['photoUrl'])
                      : const AssetImage("assets/default_avatar.png") as ImageProvider,
                ),
                title: Text(following['username']),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ProfileScreen(uid: following['uid']),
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
