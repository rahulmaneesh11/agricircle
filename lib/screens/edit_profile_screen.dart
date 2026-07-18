import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:Agricircle/resources/storage_methods.dart';
import 'package:Agricircle/utils/colors.dart';
import 'package:Agricircle/utils/utils.dart';
import 'package:image_picker/image_picker.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  const EditProfileScreen({Key? key, required this.userData}) : super(key: key);

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  Uint8List? _image;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _usernameController.text = widget.userData['username'];
    _bioController.text = widget.userData['bio'];
  }

  Future<void> _selectImage() async {
    Uint8List? img = await pickImage(ImageSource.gallery);
    if (img != null) {
      setState(() {
        _image = img;
      });
    }
  }

  Future<void> _updateProfile() async {
    setState(() {
      _isUpdating = true;
    });

    String uid = FirebaseAuth.instance.currentUser!.uid;
    String photoUrl = widget.userData['photoUrl'];

    // Upload new profile picture if changed
    if (_image != null) {
      photoUrl = await StorageMethods().uploadImageToStorage('profilePics', _image!, false);
    }

    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'username': _usernameController.text,
      'bio': _bioController.text,
      'photoUrl': photoUrl,
    });

    setState(() {
      _isUpdating = false;
    });

    if (context.mounted) {
      showSnackBar(context, "Profile updated successfully!");
      Navigator.pop(context);
    }
  }

  Future<void> _removeFollower(String followerId) async {
    String uid = FirebaseAuth.instance.currentUser!.uid;
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'followers': FieldValue.arrayRemove([followerId])
    });

    if (context.mounted) {
      showSnackBar(context, "Follower removed.");
    }
  }

  Future<void> _unfollowUser(String followingId) async {
    String uid = FirebaseAuth.instance.currentUser!.uid;
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'following': FieldValue.arrayRemove([followingId])
    });

    if (context.mounted) {
      showSnackBar(context, "Unfollowed user.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Profile"),
        actions: [
          TextButton(
            onPressed: _updateProfile,
            child: _isUpdating
                ? const CircularProgressIndicator()
                : const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundImage: _image != null
                      ? MemoryImage(_image!)
                      : NetworkImage(widget.userData['photoUrl']) as ImageProvider,
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: IconButton(
                    onPressed: _selectImage,
                    icon: const Icon(Icons.camera_alt, color: Colors.blue),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(labelText: "Username"),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bioController,
              decoration: const InputDecoration(labelText: "Bio"),
              maxLines: 2,
            ),
            const SizedBox(height: 20),
            const Text("Manage Followers", style: TextStyle(fontWeight: FontWeight.bold)),
            Expanded(
              child: StreamBuilder(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('uid', whereIn: (widget.userData['followers'] as List).isNotEmpty ? widget.userData['followers'] : ['placeholder'])
                    .snapshots(),
                builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                  if (!snapshot.hasData) return const CircularProgressIndicator();
                  if (snapshot.data!.docs.isEmpty) return const Text("No followers");

                  return ListView.builder(
                    itemCount: snapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      var follower = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: NetworkImage(follower['photoUrl']),
                        ),
                        title: Text(follower['username']),
                        trailing: IconButton(
                          icon: const Icon(Icons.remove_circle, color: Colors.red),
                          onPressed: () => _removeFollower(follower['uid']),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const Text("Following", style: TextStyle(fontWeight: FontWeight.bold)),
            Expanded(
              child: StreamBuilder(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('uid', whereIn: (widget.userData['following'] as List).isNotEmpty ? widget.userData['following'] : ['placeholder'])
                    .snapshots(),

                builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                  if (!snapshot.hasData) return const CircularProgressIndicator();
                  if (snapshot.data!.docs.isEmpty) return const Text("Not following anyone");

                  return ListView.builder(
                    itemCount: snapshot.data!.docs.length,
                    itemBuilder: (context, index) {
                      var following = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: NetworkImage(following['photoUrl']),
                        ),
                        title: Text(following['username']),
                        trailing: IconButton(
                          icon: const Icon(Icons.remove_circle, color: Colors.red),
                          onPressed: () => _unfollowUser(following['uid']),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
