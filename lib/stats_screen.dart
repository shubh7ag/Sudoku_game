import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  int played = 0;
  int won = 0;
  int bestTime = 0;
  int streak = 0;
  int dailyStreak = 0;

  @override
  void initState() {
    super.initState();
    loadStats();
  }

  Future<void> loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      played = prefs.getInt("played") ?? 0;
      won = prefs.getInt("won") ?? 0;
      bestTime = prefs.getInt("bestTime") ?? 0;
      streak = prefs.getInt("streak") ?? 0;
      dailyStreak = prefs.getInt("dailyStreak") ?? 0;
    });
  }

  String formatTime(int sec) =>
      sec == 0 ? "-" : "${sec ~/ 60}m ${sec % 60}s";

  Widget statTile(String title, String value) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(title,
                style:
                    const TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 8),
            Text(value,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("📊 Your Stats")),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(12),
        children: [
          statTile("Games Played", "$played"),
          statTile("Games Won", "$won"),
          statTile("Best Time", formatTime(bestTime)),
          statTile("Current Streak", "$streak"),
          statTile("Daily Streak", "$dailyStreak"),
        ],
      ),
    );
  }
}
