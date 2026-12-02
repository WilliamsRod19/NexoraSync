import 'package:material_ui/material_ui.dart';

class NexoraSyncApp extends StatelessWidget {
  const NexoraSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NexoraSync',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const Scaffold(
        body: Center(child: Text('NexoraSync')),
      ),
    );
  }
}
