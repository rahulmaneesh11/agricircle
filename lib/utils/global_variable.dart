import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:Agricircle/screens/add_post_screen.dart';
import 'package:Agricircle/screens/feed_screen.dart';
import 'package:Agricircle/screens/profile_screen.dart';
import 'package:Agricircle/screens/search_screen.dart';
import 'package:Agricircle/screens/notifications_screen.dart';

const webScreenSize = 600;

List<Widget> homeScreenItems = [
  const FeedScreen(),
  const SearchScreen(),
  const AddPostScreen(),
  const NotificationsScreen(),
  ProfileScreen(
    uid: FirebaseAuth.instance.currentUser!.uid,
  ),
];
