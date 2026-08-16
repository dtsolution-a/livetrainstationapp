import 'dart:io';
import 'package:image/image.dart' as img;

void main() async {
  // Load original logo
  final file = File('t:/Dt Solution/rail/assets/images/logo.png');
  final original = img.decodeImage(await file.readAsBytes());
  
  if (original == null) {
    print('Failed to load image');
    return;
  }

  // 1. Create padded foreground icon for adaptive icon
  // Let's add 25% padding on each side. So the new size is original.width * 1.5
  int newWidth = (original.width * 1.5).toInt();
  int newHeight = (original.height * 1.5).toInt();
  
  final paddedImage = img.Image(width: newWidth, height: newHeight, numChannels: 4);
  // It's transparent by default
  
  // Draw the original image in the center
  int dstX = (newWidth - original.width) ~/ 2;
  int dstY = (newHeight - original.height) ~/ 2;
  
  img.compositeImage(paddedImage, original, dstX: dstX, dstY: dstY);
  
  // Save the padded image
  final paddedFile = File('t:/Dt Solution/rail/assets/images/logo_padded.png');
  await paddedFile.writeAsBytes(img.encodePng(paddedImage));
  print('Saved logo_padded.png');

  // 2. Create monochrome notification icon
  // Android notification icons should be strictly white + alpha.
  // We'll create a 96x96 image and extract the shape of the logo.
  final resizedForNotif = img.copyResize(original, width: 96, height: 96);
  final notifImage = img.Image(width: 96, height: 96, numChannels: 4);
  
  for (int y = 0; y < resizedForNotif.height; y++) {
    for (int x = 0; x < resizedForNotif.width; x++) {
      final pixel = resizedForNotif.getPixel(x, y);
      // If the pixel is not fully transparent, make it white with the same alpha
      if (pixel.a > 0) {
        // White pixel with original alpha
        notifImage.setPixelRgba(x, y, 255, 255, 255, pixel.a);
      }
    }
  }
  
  // Save the notification icon
  final resDir = Directory('t:/Dt Solution/rail/android/app/src/main/res/drawable');
  if (!await resDir.exists()) {
    await resDir.create(recursive: true);
  }
  final notifFile = File('${resDir.path}/ic_notification.png');
  await notifFile.writeAsBytes(img.encodePng(notifImage));
  print('Saved ic_notification.png');
}
