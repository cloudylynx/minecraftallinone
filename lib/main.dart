import 'package:flutter/material.dart';
import 'ui/pages/map_page.dart';

void main() => runApp(const McApp());

class McApp extends StatelessWidget {
  const McApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MinecraftAllInOne',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7CB342),
          brightness: Brightness.dark,
        ),
      ),
      home: const MapPage(),
    );
  }
}
