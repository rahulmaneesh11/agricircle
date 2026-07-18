import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:Agricircle/models/user.dart' as model;
import 'package:Agricircle/providers/user_provider.dart';
import 'package:Agricircle/utils/colors.dart';
import 'package:Agricircle/utils/global_variable.dart';
import 'package:Agricircle/widgets/like_animation.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:translator/translator.dart';

class PostCard extends StatefulWidget {
  final Map<String, dynamic> snap;
  final bool showUserDetails;
  final bool showLikes;
  final bool showCaption;
  final bool showPostTime;

  const PostCard({
    Key? key,
    required this.snap,
    this.showUserDetails = true,
    this.showLikes = true,
    this.showCaption = true,
    this.showPostTime = true,
  }) : super(key: key);

  @override
  _PostCardState createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final translator = GoogleTranslator();
  String translatedText = "";
  String selectedLanguage = "en";
  bool isTranslating = false;

  final List<Map<String, String>> languages = [
    // Major global languages
    {"name": "English", "code": "en"},
    // Official Indian languages
    {"name": "Hindi", "code": "hi"},
    {"name": "Bengali", "code": "bn"},
    {"name": "Telugu", "code": "te"},
    {"name": "Marathi", "code": "mr"},
    {"name": "Tamil", "code": "ta"},
    {"name": "Urdu", "code": "ur"},
    {"name": "Gujarati", "code": "gu"},
    {"name": "Kannada", "code": "kn"},
    {"name": "Malayalam", "code": "ml"},
    {"name": "Odia", "code": "or"},
    {"name": "Punjabi", "code": "pa"},
    {"name": "Assamese", "code": "as"},
    {"name": "Maithili", "code": "mai"},
    // Other significant Indian languages
    {"name": "Sanskrit", "code": "sa"},
    {"name": "Kashmiri", "code": "ks"},
    {"name": "Sindhi", "code": "sd"},
    {"name": "Konkani", "code": "kok"},
    {"name": "Manipuri", "code": "mni"},
    {"name": "Dogri", "code": "doi"},
    {"name": "Bodo", "code": "brx"},
    {"name": "Santali", "code": "sat"},
    {"name": "Nepali", "code": "ne"},
  ];

  @override
  void initState() {
    super.initState();
    translateDescription();
  }

  void translateDescription() async {
    if (widget.snap['description'] != null && widget.snap['description'].isNotEmpty) {
      setState(() {
        isTranslating = true;
      });

      try {
        final Translation translation = await translator.translate(
          widget.snap['description'],
          to: selectedLanguage,
        );

        setState(() {
          translatedText = translation.text;
          isTranslating = false;
        });
      } catch (e) {
        setState(() {
          translatedText = "Translation failed";
          isTranslating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final model.User? user = Provider.of<UserProvider>(context).getUser;
    final width = MediaQuery.of(context).size.width;

    if (user == null || widget.snap.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: mobileBackgroundColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      margin: EdgeInsets.symmetric(
        horizontal: width > webScreenSize ? 0 : 8,
        vertical: 8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User header section
          if (widget.showUserDetails)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.grey[800],
                    backgroundImage: widget.snap['profImage'].isNotEmpty
                        ? NetworkImage(widget.snap['profImage'])
                        : const AssetImage('assets/default_profile.png') as ImageProvider,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.snap['username'] ?? "Unknown User",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 16,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.showPostTime && widget.snap['datePublished'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              DateFormat('MMM d, yyyy • h:mm a').format(
                                (widget.snap['datePublished'] as Timestamp).toDate(),
                              ),
                              style: TextStyle(
                                color: Colors.grey[400],
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Post image
          ClipRRect(
            borderRadius: BorderRadius.vertical(
              top: widget.showUserDetails ? Radius.zero : Radius.circular(12),
              bottom: Radius.zero,
            ),
            child: Image.network(
              widget.snap['postUrl'] ?? "",
              fit: BoxFit.cover,
              width: double.infinity,
              height: width > webScreenSize ? 400 : 300,
            ),
          ),

          // Content section
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Likes and actions
                if (widget.showLikes)
                  Row(
                    children: [
                      LikeAnimation(
                        isAnimating: widget.snap['likes'].contains(user.uid),
                        smallLike: true,
                        child: IconButton(
                          icon: Icon(
                            widget.snap['likes'].contains(user.uid)
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: widget.snap['likes'].contains(user.uid)
                                ? Colors.red
                                : Colors.white,
                          ),
                          onPressed: () {}, // TODO: Implement like function
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        "${widget.snap['likes']?.length ?? 0} likes",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      Spacer(),
                    ],
                  ),

                const SizedBox(height: 8),

                // Original caption
                if (widget.showCaption && widget.snap['description'] != null && widget.snap['description'].isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      widget.snap['description'],
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.white,
                        height: 1.4,
                      ),
                    ),
                  ),

                // Translation section
                if (widget.showCaption && widget.snap['description'] != null && widget.snap['description'].isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Divider(color: Colors.grey[700], height: 24),

                      // Translation dropdown and text
                      Row(
                        children: [
                          Text(
                            "Translate: ",
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.grey[800],
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                dropdownColor: Colors.grey[900],
                                value: selectedLanguage,
                                icon: Icon(Icons.arrow_drop_down, color: Colors.white),
                                style: TextStyle(color: Colors.white, fontSize: 14),
                                onChanged: (String? newLang) {
                                  if (newLang != null) {
                                    setState(() {
                                      selectedLanguage = newLang;
                                    });
                                    translateDescription();
                                  }
                                },
                                items: languages.map((lang) {
                                  return DropdownMenuItem<String>(
                                    value: lang["code"],
                                    child: Text(
                                      lang["name"]!,
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      if (isTranslating)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Translating...",
                                style: TextStyle(
                                  color: Colors.grey[400],
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (translatedText.isNotEmpty)
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.grey[900],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            translatedText,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white70,
                              height: 1.4,
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}