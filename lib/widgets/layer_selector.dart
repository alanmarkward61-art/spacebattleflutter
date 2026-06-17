import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../logic/game_state_3d.dart';
import '../models/grid_helper.dart';

class LayerSelector extends StatelessWidget {
  const LayerSelector({Key? key}) : super(key: key);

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
    final gameState = context.watch<GameState3D>();
    
    return Container(
      height: 60,
      color: Colors.black87,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: ZLayer.values.map((layer) {
          bool isActive = gameState.activeLayer == layer;
          Color color = _getLayerColor(layer);
          return GestureDetector(
            onTap: () => context.read<GameState3D>().setActiveLayer(layer),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isActive ? color : color.withOpacity(0.2),
                border: Border.all(color: color, width: isActive ? 3 : 1),
                borderRadius: BorderRadius.circular(8),
                boxShadow: isActive ? [BoxShadow(color: color, blurRadius: 10)] : [],
              ),
              child: Center(
                child: Text(
                  'Z${layer.index + 1}',
                  style: TextStyle(color: isActive ? Colors.white : color, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
