import 'dart:js_interop';

import 'package:image_picker/image_picker.dart';

/// Définie dans web/lecture_photo.js.
@JS('lireTextePhoto')
external JSPromise<JSString> _lire(JSUint8Array octets);

Future<String> lireTextePhoto(XFile photo) async =>
    (await _lire((await photo.readAsBytes()).toJS).toDart).toDart;
