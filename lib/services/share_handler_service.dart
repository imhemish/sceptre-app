import 'dart:async';
import 'package:flutter/material.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import 'package:sceptre_app/screens/verification_screen.dart';

class ShareHandlerService {
  static StreamSubscription? _streamSubscription;
  static final ReceiveSharingIntent receiveSharingIntent = ReceiveSharingIntent.instance;

  static void initialize(BuildContext context) {
    // Handle text/url sharing while app is running
    _streamSubscription = receiveSharingIntent.getMediaStream().listen(
      (List<SharedMediaFile> l) {
        print(l.first.type.value);
        _handleSharedMedia(context, l);
      },
      onError: (err) {
        debugPrint('Error receiving text: $err');
      },
    );

    // Check for initial shared media (when app was closed)
    receiveSharingIntent.getInitialMedia().then((List<SharedMediaFile> value) {
      if (value.isNotEmpty) {
        print(value.first.type.value);
        _handleSharedMedia(context, value);
      }
    });
  }

  static void _handleSharedText(BuildContext context, String text) {
    print("text stuff called");
    // Check if it's a URL or plain text
    final urlPattern = RegExp(
      r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$',
    );

    SharedContentType type;
    if (urlPattern.hasMatch(text.trim())) {
      type = SharedContentType.url;
    } else {
      type = SharedContentType.text;
    }

    print(type);
    print("navigating");
    // Navigate to verification screen
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => VerificationScreen(
          contentType: type,
          content: text,
        ),
      ),
    );
  }

  static void _handleSharedMedia(BuildContext context, List<SharedMediaFile> media) {
    if (media.isEmpty) return;

    final file = media.first;
    final path = file.path;

    final isText = media.first.type == SharedMediaType.text;

    if (isText) {
      _handleSharedText(context, path);
      return;
    }

    // Determine if it's an image or video
    final isImage = path.toLowerCase().endsWith('.jpg') ||
        path.toLowerCase().endsWith('.jpeg') ||
        path.toLowerCase().endsWith('.png') ||
        path.toLowerCase().endsWith('.gif') ||
        path.toLowerCase().endsWith('.webp');

    final isVideo = path.toLowerCase().endsWith('.mp4') ||
        path.toLowerCase().endsWith('.mov') ||
        path.toLowerCase().endsWith('.avi') ||
        path.toLowerCase().endsWith('.mkv') ||
        path.toLowerCase().endsWith('.webm');

    if (isImage) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => VerificationScreen(
            contentType: SharedContentType.image,
            filePath: path,
          ),
        ),
      );
    } else if (isVideo) {
      // Show dialog to ask user what type of verification they want
      _showVideoVerificationDialog(context, path);
    }
  }

  static void _showVideoVerificationDialog(BuildContext context, String videoPath) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Video Verification'),
        content: const Text('What would you like to check for in this video?'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => VerificationScreen(
                    contentType: SharedContentType.videoFakeNews,
                    filePath: videoPath,
                  ),
                ),
              );
            },
            child: const Text('Fake News Detection'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => VerificationScreen(
                    contentType: SharedContentType.videoDeepfake,
                    filePath: videoPath,
                  ),
                ),
              );
            },
            child: const Text('Deepfake Detection'),
          ),
        ],
      ),
    );
  }

  static void dispose() {
    _streamSubscription?.cancel();
  }
}

enum SharedContentType {
  text,
  url,
  image,
  videoFakeNews,
  videoDeepfake,
}
