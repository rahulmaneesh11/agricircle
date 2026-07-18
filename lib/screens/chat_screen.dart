import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';

class ChatScreen extends StatefulWidget {
  final String currentUserId;
  final String receiverId;

  const ChatScreen({Key? key, required this.currentUserId, required this.receiverId}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  final AudioPlayer _player = AudioPlayer();
  bool _isTyping = false;
  bool _isRecording = false;
  String _audioPath = '';
  String receiverName = "Loading...";
  Timer? _recordingTimer;

  @override
  void initState() {
    super.initState();
    _initRecorder();
    _fetchReceiverName();
  }

  Future<void> _fetchReceiverName() async {
    var userSnap = await FirebaseFirestore.instance.collection('users').doc(widget.receiverId).get();
    setState(() {
      receiverName = userSnap.data()?['username'] ?? "Unknown";
    });
  }

  Future<void> _initRecorder() async {
    await _recorder.openRecorder();
  }

  Future<void> _startRecording() async {
    final directory = await getApplicationDocumentsDirectory();
    _audioPath = '${directory.path}/audio_message.aac';

    await _recorder.startRecorder(toFile: _audioPath);
    setState(() => _isRecording = true);
  }

  Future<void> _stopRecording() async {
    if (!_isRecording) return;

    await _recorder.stopRecorder();
    setState(() => _isRecording = false);

    if (File(_audioPath).existsSync()) {
      _uploadAudio();
    }
  }

  Future<void> _uploadAudio() async {
    if (_audioPath.isEmpty) return;
    File audioFile = File(_audioPath);
    if (!audioFile.existsSync()) return;

    final ref = FirebaseStorage.instance.ref().child('voice_messages/${DateTime.now().millisecondsSinceEpoch}.aac');
    await ref.putFile(audioFile);
    String audioUrl = await ref.getDownloadURL();
    _sendMessage(audioUrl, true);
  }

  void _sendMessage(String message, bool isAudio) async {
    FirebaseFirestore.instance.collection('chats').add({
      'senderId': widget.currentUserId,
      'receiverId': widget.receiverId,
      'chatParticipants': [widget.currentUserId, widget.receiverId],
      'message': message,
      'isAudio': isAudio,
      'timestamp': FieldValue.serverTimestamp(),
    });
    _messageController.clear();
    setState(() => _isTyping = false);
  }

  Future<void> _playAudio(String url) async {
    await _player.play(UrlSource(url));
  }

  @override
  void dispose() {
    _recorder.closeRecorder();
    _player.dispose();
    _messageController.dispose();
    _recordingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.blueGrey,
              child: Icon(Icons.person, color: Colors.white),
            ),
            SizedBox(width: 10),
            Text(receiverName, style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .where(Filter.or(
                Filter.and(Filter('senderId', isEqualTo: widget.currentUserId), Filter('receiverId', isEqualTo: widget.receiverId)),
                Filter.and(Filter('senderId', isEqualTo: widget.receiverId), Filter('receiverId', isEqualTo: widget.currentUserId)),
              ))
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const Center(child: Text("Error loading messages."));
                }

                final messages = snapshot.data?.docs ?? [];

                if (messages.isEmpty) {
                  return const Center(child: Text("No messages yet!"));
                }

                return ListView.builder(
                  reverse: true,
                  padding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    var chat = messages[index].data() as Map<String, dynamic>;
                    bool isMe = chat['senderId'] == widget.currentUserId;
                    bool isAudio = chat['isAudio'] ?? false;
                    String message = chat['message'] ?? "No message";
                    DateTime? timestamp = chat['timestamp'] != null
                        ? (chat['timestamp'] as Timestamp).toDate()
                        : null;

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isMe ? Colors.blue : Colors.grey[300],
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            isAudio
                                ? IconButton(
                              icon: Icon(Icons.play_arrow, color: isMe ? Colors.white : Colors.black),
                              onPressed: () => _playAudio(message),
                            )
                                : Text(
                              message,
                              style: TextStyle(
                                color: isMe ? Colors.white : Colors.black,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 5),
                            if (timestamp != null)
                              Text(
                                DateFormat('hh:mm a').format(timestamp),
                                style: TextStyle(
                                  color: isMe ? Colors.white70 : Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: "Type a message...",
                      filled: true,
                      fillColor: Colors.grey[200],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                    ),
                    onChanged: (text) {
                      setState(() {
                        _isTyping = text.isNotEmpty;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                _isTyping
                    ? IconButton(
                  icon: const Icon(Icons.send, color: Colors.blue),
                  onPressed: () {
                    if (_messageController.text.isNotEmpty) {
                      _sendMessage(_messageController.text, false);
                      setState(() => _isTyping = false);
                    }
                  },
                )
                    : GestureDetector(
                  onLongPress: _startRecording,
                  onLongPressUp: _stopRecording,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isRecording ? Colors.red : Colors.blue,
                    ),
                    child: Icon(
                      _isRecording ? Icons.stop : Icons.mic,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
