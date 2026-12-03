import 'package:flutter/widget_previews.dart';
import 'package:material_ui/material_ui.dart';

import '../flavors.dart';

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(F.title)),
      body: Center(child: Text('Hello ${F.title}')),
    );
  }
}

@Preview(name: 'Home page')
Widget homePagePreview() => const MyHomePage();
