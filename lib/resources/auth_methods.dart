import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:Agricircle/models/user.dart' as model;
import 'package:Agricircle/resources/storage_methods.dart';
import 'package:uuid/uuid.dart';

class AuthMethods {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get user details
  Future<model.User> getUserDetails() async {
    User currentUser = _auth.currentUser!;
    DocumentSnapshot documentSnapshot =
    await _firestore.collection('users').doc(currentUser.uid).get();
    return model.User.fromSnap(documentSnapshot);
  }

  // Signing Up User
  Future<String> signUpUser({
    required String email,
    required String password,
    required String username,
    required String bio,
    required Uint8List file,
  }) async {
    String res = "Some error Occurred";
    try {
      if (email.isNotEmpty &&
          password.isNotEmpty &&
          username.isNotEmpty &&
          bio.isNotEmpty &&
          file.isNotEmpty) {
        // Registering user in Firebase Auth
        UserCredential cred = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        // Upload profile image
        String photoUrl = await StorageMethods()
            .uploadImageToStorage('profilePics', file, false);

        // Creating user model
        model.User user = model.User(
          username: username,
          uid: cred.user!.uid,
          photoUrl: photoUrl,
          email: email,
          bio: bio,
          followers: [],
          following: [],
        );

        // Adding user to Firestore
        await _firestore.collection("users").doc(cred.user!.uid).set(user.toJson());

        res = "success";
      } else {
        res = "Please enter all the fields";
      }
    } catch (err) {
      return err.toString();
    }
    return res;
  }

  // Logging in user
  Future<String> loginUser({
    required String email,
    required String password,
  }) async {
    String res = "Some error Occurred";
    try {
      if (email.isNotEmpty && password.isNotEmpty) {
        await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        res = "success";
      } else {
        res = "Please enter all the fields";
      }
    } catch (err) {
      return err.toString();
    }
    return res;
  }

  // 🔹 Reset Password Function (NEW)
  Future<String> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return "Password reset email sent! Check your inbox.";
    } on FirebaseAuthException catch (e) {
      return e.message ?? "Error sending reset email.";
    }
  }

  // Sign out user
  Future<void> signOut() async {
    await _auth.signOut();
  }
}

class FirestoreMethods {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Upload post method
  Future<String> uploadPost({
    required String userId,
    required String username,
    required String profileImage,
    required String postImageUrl,
    required String caption,
  }) async {
    String postId = const Uuid().v4(); // Generate unique post ID
    try {
      await _firestore.collection('posts').doc(postId).set({
        'postId': postId,
        'userId': userId,
        'username': username,
        'profileImage': profileImage,
        'postImage': postImageUrl,
        'caption': caption,
        'timestamp': FieldValue.serverTimestamp(),
        'likes': [],
      });
      return "success";
    } catch (e) {
      return e.toString();
    }
  }
}
