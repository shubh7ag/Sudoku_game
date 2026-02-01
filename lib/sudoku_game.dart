import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SudokuGame extends StatefulWidget {
  final bool daily;
  const SudokuGame({super.key, required this.daily});

  @override
  State<SudokuGame> createState() => _SudokuGameState();
}

class _SudokuGameState extends State<SudokuGame> {
  static const saveKey = "saved_game";

  late List<List<int>> board, solution, initial;
  Set<String> errorCells = {};

  int selectedRow = -1, selectedCol = -1;
  int mistakes = 0, seconds = 0;
  bool paused = false;

  Timer? timer;

  String cellKey(int r, int c) => "$r-$c";

  @override
  void initState() {
    super.initState();
    startGame();
  }

  /* ======================
     GAME START / RESUME
     ====================== */
  int todaySeed() =>
      DateTime.now().toIso8601String().substring(0, 10).hashCode;

  Future<void> startGame() async {
    final prefs = await SharedPreferences.getInstance();

    if (prefs.getBool(saveKey) == true) {
      board = decode(prefs.getString("board")!);
      solution = decode(prefs.getString("solution")!);
      initial = decode(prefs.getString("initial")!);
      errorCells = prefs.getStringList("errors")!.toSet();
      mistakes = prefs.getInt("mistakes")!;
      seconds = prefs.getInt("seconds")!;
    } else {
      final gen =
          SudokuGenerator(seed: widget.daily ? todaySeed() : null);
      board = gen.generate(45);
      solution = gen.solution;
      initial = board.map((r) => List<int>.from(r)).toList();
      mistakes = 0;
      seconds = 0;
    }

    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!paused) setState(() => seconds++);
    });

    setState(() {});
  }

  Future<void> saveGame() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("board", encode(board));
    await prefs.setString("solution", encode(solution));
    await prefs.setString("initial", encode(initial));
    await prefs.setStringList("errors", errorCells.toList());
    await prefs.setInt("mistakes", mistakes);
    await prefs.setInt("seconds", seconds);
    await prefs.setBool(saveKey, true);
  }

  /* ======================
     STATS (WIN)
     ====================== */
  Future<void> updateStatsOnWin() async {
    final prefs = await SharedPreferences.getInstance();

    int played = (prefs.getInt("played") ?? 0) + 1;
    int won = (prefs.getInt("won") ?? 0) + 1;
    int bestTime = prefs.getInt("bestTime") ?? 0;
    int streak = (prefs.getInt("streak") ?? 0) + 1;

    if (bestTime == 0 || seconds < bestTime) {
      bestTime = seconds;
    }

    await prefs.setInt("played", played);
    await prefs.setInt("won", won);
    await prefs.setInt("bestTime", bestTime);
    await prefs.setInt("streak", streak);
  }

  /* ======================
     INPUT
     ====================== */
  void enter(int num) {
    if (selectedRow == -1 || selectedCol == -1) return;
    if (initial[selectedRow][selectedCol] != 0) return;

    setState(() {
      board[selectedRow][selectedCol] = num;

      if (solution[selectedRow][selectedCol] == num) {
        errorCells.remove(cellKey(selectedRow, selectedCol));
      } else {
        if (!errorCells.contains(cellKey(selectedRow, selectedCol))) {
          errorCells.add(cellKey(selectedRow, selectedCol));
          mistakes++;
          HapticFeedback.mediumImpact();
        }
        if (mistakes >= 3) {
          gameOver();
          return;
        }
      }
    });

    checkWin();
  }

  void erase() {
    if (selectedRow == -1 || selectedCol == -1) return;
    if (initial[selectedRow][selectedCol] != 0) return;

    setState(() {
      board[selectedRow][selectedCol] = 0;
      errorCells.remove(cellKey(selectedRow, selectedCol));
    });
  }

  /* ======================
     WIN / LOSE / PAUSE
     ====================== */
  Future<void> checkWin() async {
    for (int r = 0; r < 9; r++) {
      for (int c = 0; c < 9; c++) {
        if (board[r][c] != solution[r][c]) return;
      }
    }

    timer?.cancel();
    await updateStatsOnWin();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("🎉 You Win!"),
        content: Text("Time: ${time()}"),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.popUntil(context, (r) => r.isFirst),
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  void gameOver() {
    timer?.cancel();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("❌ Game Over"),
        content: const Text("You made 3 mistakes"),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.popUntil(context, (r) => r.isFirst),
            child: const Text("OK"),
          )
        ],
      ),
    );
  }

  void showPauseDialog() {
    paused = true;
    timer?.cancel();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("Game Paused"),
        actions: [
          TextButton(
            child: const Text("Resume"),
            onPressed: () {
              Navigator.pop(context);
              paused = false;
              timer = Timer.periodic(
                const Duration(seconds: 1),
                (_) => setState(() => seconds++),
              );
            },
          ),
          TextButton(
            child: const Text("Save & Exit"),
            onPressed: () async {
              await saveGame();
              Navigator.popUntil(context, (r) => r.isFirst);
            },
          ),
        ],
      ),
    );
  }

  /* ======================
     UI HELPERS
     ====================== */
  Border sudokuBorder(int row, int col) {
    return Border(
      top: BorderSide(width: row % 3 == 0 ? 2.5 : 0.5),
      left: BorderSide(width: col % 3 == 0 ? 2.5 : 0.5),
      right: BorderSide(width: col == 8 ? 2.5 : 0.5),
      bottom: BorderSide(width: row == 8 ? 2.5 : 0.5),
    );
  }

  String time() =>
      "${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}";

  /* ======================
     BUILD
     ====================== */
  @override
  Widget build(BuildContext context) {
    if (board.isEmpty) return const SizedBox();

    return Scaffold(
      appBar: AppBar(
        title: Text("⏱ ${time()}   ❌ $mistakes"),
        actions: [
          IconButton(
            icon: const Icon(Icons.pause),
            onPressed: showPauseDialog,
          )
        ],
      ),
      body: Column(
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 9),
              itemCount: 81,
              itemBuilder: (_, i) {
                final r = i ~/ 9;
                final c = i % 9;

                final isSelected =
                    r == selectedRow && c == selectedCol;
                final sameLine =
                    r == selectedRow || c == selectedCol;

                Color bg = Colors.white;
                if (errorCells.contains(cellKey(r, c))) {
                  bg = Colors.red.shade300;
                } else if (isSelected) {
                  bg = Colors.blue.shade200;
                } else if (sameLine) {
                  bg = Colors.blue.shade50;
                }

                return GestureDetector(
                  onTap: () => setState(() {
                    selectedRow = r;
                    selectedCol = c;
                  }),
                  child: Container(
                    decoration: BoxDecoration(
                      border: sudokuBorder(r, c),
                      color: bg,
                    ),
                    child: Center(
                      child: Text(
                        board[r][c] == 0 ? "" : "${board[r][c]}",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: initial[r][c] != 0
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: initial[r][c] != 0
                              ? Colors.black
                              : Colors.blue.shade700,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: erase, child: const Text("Erase")),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 9),
            itemCount: 9,
            itemBuilder: (_, i) => ElevatedButton(
              onPressed: () => enter(i + 1),
              child: Text("${i + 1}"),
            ),
          )
        ],
      ),
    );
  }
}

/* ======================
   GENERATOR + HELPERS
   ====================== */
class SudokuGenerator {
  final Random rnd;
  late List<List<int>> solution;

  SudokuGenerator({int? seed}) : rnd = Random(seed);

  List<List<int>> generate(int remove) {
    solution = List.generate(9, (_) => List.filled(9, 0));
    fill(0, 0);

    final puzzle =
        solution.map((r) => List<int>.from(r)).toList();

    int removed = 0;
    while (removed < remove) {
      int r = rnd.nextInt(9);
      int c = rnd.nextInt(9);
      if (puzzle[r][c] != 0) {
        puzzle[r][c] = 0;
        removed++;
      }
    }
    return puzzle;
  }

  bool fill(int r, int c) {
    if (r == 9) return true;
    int nr = c == 8 ? r + 1 : r;
    int nc = c == 8 ? 0 : c + 1;

    final nums = List.generate(9, (i) => i + 1)..shuffle(rnd);
    for (final n in nums) {
      if (safe(r, c, n)) {
        solution[r][c] = n;
        if (fill(nr, nc)) return true;
      }
    }
    solution[r][c] = 0;
    return false;
  }

  bool safe(int r, int c, int v) {
    for (int i = 0; i < 9; i++) {
      if (solution[r][i] == v ||
          solution[i][c] == v ||
          solution[(r ~/ 3) * 3 + i ~/ 3]
                  [(c ~/ 3) * 3 + i % 3] ==
              v) return false;
    }
    return true;
  }
}

String encode(List<List<int>> b) =>
    b.map((r) => r.join(",")).join(";");

List<List<int>> decode(String s) => s
    .split(";")
    .map((r) => r.split(",").map(int.parse).toList())
    .toList();
