import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../logic/game_state_3d.dart';
import '../widgets/layer_selector.dart';
import '../widgets/grid_3d_slice.dart';
import '../models/grid_helper.dart';

class SlicerScreen extends StatelessWidget {
  const SlicerScreen({Key? key}) : super(key: key);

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
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [glowColor.withOpacity(0.15), Colors.black],
                radius: 1.0,
              ),
            ),
            child: Column(
              children: [
                const LayerSelector(),
                const SizedBox(height: 10),
                const Text('ENEMY SECTOR', style: TextStyle(color: Colors.redAccent, fontFamily: 'Courier', fontSize: 16)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Grid3DSlice(
                      board: gameState.computerBoard,
                      zLayer: gameState.activeLayer,
                      isPlayerBoard: false,
                      onCellTap: gameState.phase == GamePhase.playerTurn
                          ? (coord) => gameState.fireAtComputer(coord)
                          : null,
                    ),
                  ),
                ),
                const Text('YOUR SECTOR', style: TextStyle(color: Colors.greenAccent, fontFamily: 'Courier', fontSize: 16)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Grid3DSlice(
                      board: gameState.playerBoard,
                      zLayer: gameState.activeLayer,
                      isPlayerBoard: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
