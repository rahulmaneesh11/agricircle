import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:Agricircle/utils/colors.dart';
import 'package:Agricircle/utils/global_variable.dart';
import 'package:Agricircle/screens/add_post_screen.dart';
class MobileScreenLayout extends StatefulWidget {
  const MobileScreenLayout({Key? key}) : super(key: key);

  @override
  State<MobileScreenLayout> createState() => _MobileScreenLayoutState();
}

class _MobileScreenLayoutState extends State<MobileScreenLayout> {
  int _page = 0;
  late PageController pageController; // for tabs animation

  @override
  void initState() {
    super.initState();
    pageController = PageController();
  }

  @override
  void dispose() {
    super.dispose();
    pageController.dispose();
  }

  void onPageChanged(int page) {
    setState(() {
      _page = page;
    });
  }

  void navigationTapped(int page) {
    //Animating Page
    pageController.jumpToPage(page);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: pageController,
        onPageChanged: onPageChanged,
        children: homeScreenItems,
      ),
      bottomNavigationBar: CupertinoTabBar(
        backgroundColor: mobileBackgroundColor,
        items: <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(
              Icons.home,
              color: (_page == 0) ? primaryColor : secondaryColor,
            ),
            label: '',
            backgroundColor: primaryColor,
          ),
          BottomNavigationBarItem(
              icon: Icon(
                Icons.search,
                color: (_page == 1) ? primaryColor : secondaryColor,
              ),
              label: '',
              backgroundColor: primaryColor),
          BottomNavigationBarItem(
              icon: Icon(
                Icons.add_circle,
                color: (_page == 2) ? primaryColor : secondaryColor,
              ),
              label: '',
              backgroundColor: primaryColor),
          BottomNavigationBarItem(
            icon: Icon(
              Icons.favorite,
              color: (_page == 3) ? primaryColor : secondaryColor,
            ),
            label: '',
            backgroundColor: primaryColor,
          ),
          BottomNavigationBarItem(
            icon: Icon(
              Icons.person,
              color: (_page == 4) ? primaryColor : secondaryColor,
            ),
            label: '',
            backgroundColor: primaryColor,
          ),
        ],
        onTap: (index) async {
    if (index == 2) {
    debugPrint("Navigating to AddPostScreen...");

    // ✅ Wait for AddPostScreen to return
    final result = await Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => AddPostScreen()),
    );

    // ✅ If posting was successful, move to FeedScreen (index 0)
    if (result == true) {
    debugPrint("Post successful. Navigating to FeedScreen.");
    pageController.jumpToPage(0);
    } else {
    debugPrint("Returned from AddPostScreen without posting.");
    }
    } else {
    debugPrint("Navigating to index: $index");
    pageController.jumpToPage(index);
    }
    },
      currentIndex: _page,
      ),
    );
  }
}
