import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../logic/game_state_3d.dart';
import '../widgets/layer_selector.dart';
import '../widgets/grid_3d_slice.dart';
import '../widgets/isometric_3d_view.dart';
import '../models/grid_helper.dart';
import '../models/ship_3d.dart';
import '../models/board_3d.dart';
import '../widgets/video_background.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({Key? key}) : super(key: key);

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {

  Color _getLayerColor(ZLayer layer) {
    switch (layer) {
      case ZLayer.red: return Colors.red;
      case ZLayer.orange: return Colors.orange;
      case ZLayer.yellow: return Colors.yellow;
      case ZLayer.green: return Colors.green;
      case ZLayer.blue: return Colors.blue;
      case ZLayer.purple: return Colors.purple;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameState3D>(
      builder: (context, gameState, child) {
        if (gameState.phase == GamePhase.setup) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            gameState.resetGame();
          });
          return const Scaffold(backgroundColor: Colors.black, body: Center(child: CircularProgressIndicator()));
        }

        Color glowColor = _getLayerColor(gameState.activeLayer);

        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: glowColor.withOpacity(0.2),
            title: Text('Space Battle 3D', style: TextStyle(color: glowColor, fontFamily: 'Courier', fontWeight: FontWeight.bold)),
            actions: [
              DropdownButton<AIDifficulty>(
                value: gameState.difficulty,
                dropdownColor: Colors.black87,
                underline: const SizedBox(),
                icon: const Icon(Icons.psychology, color: Colors.orangeAccent),
                onChanged: (AIDifficulty? newValue) {
                  if (newValue != null) gameState.setDifficulty(newValue);
                },
                items: AIDifficulty.values.map((AIDifficulty type) {
                  return DropdownMenuItem<AIDifficulty>(
                    value: type,
                    child: Text(
                      type.name.toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(Icons.whatshot, color: gameState.megaBombModeActive ? Colors.redAccent : (gameState.megaBombCharges > 0 ? Colors.white : Colors.white24)),
                tooltip: "Mega Bombs: ${gameState.megaBombCharges}",
                onPressed: gameState.megaBombCharges > 0 ? () => gameState.toggleMegaBomb() : null,
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () {
                  gameState.toggleViewingEnemy();
                },
                icon: Icon(Icons.swap_horiz, color: gameState.viewingEnemy ? Colors.redAccent : Colors.greenAccent),
                label: Text(
                  gameState.viewingEnemy ? "ENEMY SECTOR" : "YOUR SECTOR",
                  style: TextStyle(color: gameState.viewingEnemy ? Colors.redAccent : Colors.greenAccent, fontWeight: FontWeight.bold),
                ),
              )
            ],
          ),
          body: Column(
            children: [
              Container(
                color: Colors.white.withOpacity(0.05),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 1,
                      child: gameState.viewingEnemy 
                          ? const SizedBox.shrink() 
                          : _buildShipCounts(gameState.playerBoard, "YOUR FLEET (SUNK)", Colors.greenAccent),
                    ),
                    Expanded(
                      flex: 1,
                      child: Center(
                        child: Text(
                          gameState.bannerText,
                          style: TextStyle(
                            color: gameState.bannerColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: gameState.viewingEnemy 
                          ? _buildShipCounts(gameState.computerBoard, "ENEMY FLEET (SUNK)", Colors.redAccent)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          colors: [glowColor.withOpacity(0.15), Colors.black],
                          radius: 1.0,
                        ),
                      ),
                      child: gameState.currentViewMode == ViewMode.slicer2D 
                          ? _buildSlicerView(gameState) 
                          : _buildGlobal3DView(gameState),
                    ),
                    if (gameState.phase == GamePhase.gameOver)
                      Positioned.fill(
                        child: VideoBackground(
                          videoPath: gameState.playerWon ? 'assets/video/Epicwin.mp4' : 'assets/video/Epicfail.mp4',
                        ),
                      ),
                    if (gameState.phase == GamePhase.gameOver)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            border: Border.all(color: gameState.playerWon ? Colors.greenAccent : Colors.redAccent, width: 2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                gameState.playerWon ? "VICTORY!" : "DEFEAT!",
                                style: TextStyle(
                                  color: gameState.playerWon ? Colors.greenAccent : Colors.redAccent,
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white10,
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                ),
                                icon: const Icon(Icons.refresh),
                                label: const Text("PLAY AGAIN"),
                                onPressed: () {
                                  gameState.resetGame();
                                },
                              )
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: BottomNavigationBar(
            backgroundColor: Colors.black,
            selectedItemColor: glowColor,
            unselectedItemColor: Colors.grey,
            currentIndex: gameState.currentViewMode == ViewMode.slicer2D ? 0 : 1,
            onTap: (index) {
              if (index == 0) gameState.setViewMode(ViewMode.slicer2D);
              if (index == 1) gameState.setViewMode(ViewMode.global3D);
            },
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.layers), label: 'Slicer View'),
              BottomNavigationBarItem(icon: Icon(Icons.view_in_ar), label: 'Global 3D View'),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSlicerView(GameState3D gameState) {
    return Column(
      children: [
        const LayerSelector(),
        const SizedBox(height: 20),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: AspectRatio(
              aspectRatio: 1.0,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: gameState.viewingEnemy 
                  ? Grid3DSlice(
                      key: const ValueKey('enemy'),
                      board: gameState.computerBoard,
                      zLayer: gameState.activeLayer,
                      isPlayerBoard: false,
                      onCellTap: gameState.phase == GamePhase.playerTurn
                          ? (coord) => gameState.fireAtComputer(coord)
                          : null,
                    )
                  : Grid3DSlice(
                      key: const ValueKey('player'),
                      board: gameState.playerBoard,
                      zLayer: gameState.activeLayer,
                      isPlayerBoard: true,
                    ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGlobal3DView(GameState3D gameState) {
    return Column(
      children: [
        const SizedBox(height: 20),
        Expanded(
          child: InteractiveViewer(
            boundaryMargin: const EdgeInsets.all(double.infinity),
            minScale: 0.5,
            maxScale: 3.0,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Isometric3DView(
                key: ValueKey(gameState.viewingEnemy),
                board: gameState.viewingEnemy ? gameState.computerBoard : gameState.playerBoard,
                isPlayerBoard: !gameState.viewingEnemy,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShipCounts(Board3D board, String title, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
        const SizedBox(height: 4),
        Text("Warships: ${board.getSunkShips(ShipType3D.warship)}/${board.getTotalShips(ShipType3D.warship)} Sunk", style: TextStyle(color: color.withOpacity(0.8), fontSize: 10)),
        Text("Vanguards: ${board.getSunkShips(ShipType3D.vanguard)}/${board.getTotalShips(ShipType3D.vanguard)} Sunk", style: TextStyle(color: color.withOpacity(0.8), fontSize: 10)),
        Text("Shuttles: ${board.getSunkShips(ShipType3D.shuttle)}/${board.getTotalShips(ShipType3D.shuttle)} Sunk", style: TextStyle(color: color.withOpacity(0.8), fontSize: 10)),
      ],
    );
  }
}
