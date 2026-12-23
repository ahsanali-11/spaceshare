import 'package:flutter/material.dart';
import 'space_image.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar(this.url, {super.key, this.size = 40});
  final String url;
  final double size;
  @override
  Widget build(BuildContext context) => url.isEmpty
      ? CircleAvatar(
          radius: size / 2, child: Icon(Icons.person, size: size / 2))
      : ClipOval(child: SpaceImage(source: url, width: size, height: size));
}
