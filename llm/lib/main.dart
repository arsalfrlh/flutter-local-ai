import 'package:ailocal/screens/chat_screen.dart';
import 'package:flutter_edge_ai/engine.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:flutter/material.dart';
// jika kompilasi kotlin error tambahkan "kotlin.incremental=false" di "android/gradle.properties"
// tambahkan permision internet di "android/app/src/main/AndroidManifest.xml"
// ubah mindSdk jadi "minSdk = 30" di file "android/app/build.gradle.kts"
// simpan model llm di folder "assets" dan tambahkan asset di "pubspec.yaml" folder path modelnya

void main() async{
  WidgetsFlutterBinding.ensureInitialized();
  // Inisialisasi engine LiteRT-LM.
  await FlutterEdgeAi.initialize(
    inferenceEngines: const [
      LiteRtLmEngine(),
    ],
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Local AI Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
      ),
      home: ChatScreen(),
    );
  }
}