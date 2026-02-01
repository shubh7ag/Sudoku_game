import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sudoku_game.dart';
import 'stats_screen.dart';

void main() {
  runApp(const SudokuApp());
}

class SudokuApp extends StatefulWidget {
  const SudokuApp({super.key});

  @override
  State<SudokuApp> createState() => _SudokuAppState();
}

class _SudokuAppState extends State<SudokuApp> {
  ThemeMode mode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    loadTheme();
  }

  void loadTheme() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      mode = p.getBool("dark") == true ? ThemeMode.dark : ThemeMode.light;
    });
  }

  
  void toggleTheme() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      mode = mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
    p.setBool("dark", mode == ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      themeMode: mode,
      home: HomeScreen(toggleTheme: toggleTheme),
    );
  }
}

class HomeScreen extends StatelessWidget {
  final VoidCallback toggleTheme;
  const HomeScreen({super.key, required this.toggleTheme});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Sudoku"),
        actions: [
          IconButton(
              icon: const Icon(Icons.bar_chart),
              onPressed: () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const StatsScreen()));
              }),
          IconButton(
              icon: const Icon(Icons.dark_mode),
              onPressed: toggleTheme),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            playBtn(context, "New Game", false),
            playBtn(context, "Daily Challenge", true),
          ],
        ),
      ),
    );
  }

  Widget playBtn(BuildContext ctx, String text, bool daily) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(minimumSize: const Size(220, 50)),
        onPressed: () {
          Navigator.push(
            ctx,
            MaterialPageRoute(
              builder: (_) => SudokuGame(daily: daily),
            ),
          );
        },
        child: Text(text),
      ),
    );
  }
}
