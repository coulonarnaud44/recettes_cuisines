import 'package:flutter/material.dart';

import 'communs.dart';

/// Montre une photo en grand, à agrandir avec deux doigts.
Future<void> voirPhoto(BuildContext context, String photo) => Navigator.push(
      context,
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
          body: InteractiveViewer(
            maxScale: 5,
            child: Center(child: PhotoCarnet(photo, ajustement: BoxFit.contain)),
          ),
        ),
      ),
    );
