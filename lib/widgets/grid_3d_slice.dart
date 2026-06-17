import 'dart:ui';
import 'package:flutter/material.dart';
import '../models/board_3d.dart';
import '../models/coordinate_3d.dart';
import '../models/grid_helper.dart';
import '../models/ship_3d.dart';

class Grid3DSlice extends StatelessWidget {
  final Board3D board;
  final ZLayer zLayer;
  final bool isPlayerBoard;
  final Function(Coordinate3D)? onCellTap;

  const Grid3DSlice({
    Key? key,
    required this.board,
    required this.zLayer,
    required this.isPlayerBoard,
    this.onCellTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    int gridWidth = GridHelper.size + 1; 

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: gridWidth,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: gridWidth * gridWidth,
      itemBuilder: (context, index) {
        int col = index % gridWidth;
        int row = index ~/ gridWidth;

        if (row == 0 && col == 0) return const SizedBox();

        if (row == 0) {
          return Center(
            child: Text(
              String.fromCharCode(64 + col),
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white54),
            ),
          );
        }

        if (col == 0) {
          return Center(
            child: Text(
              row.toString(),
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white54),
            ),
          );
        }

        int x = col - 1;
        int y = row - 1;
        int z = zLayer.index;
        Coordinate3D coord = Coordinate3D(x, y, z);
        int cellState = board.grid[coord.index];
        
        Ship3D? ship;
        // Also get ship if it was a hit so we can reveal it!
        if ((isPlayerBoard && cellState == GridHelper.ship) || cellState == GridHelper.hit) {
          ship = board.getShipAt(coord);
        }
        
        bool isZ = ship?.orientation == Axis3D.z;
        Color layerColor = _getLayerColor(z);
        Color glowColor = isZ ? Colors.white : layerColor;

        return GestureDetector(
          onTap: () => onCellTap?.call(coord),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: ship != null && cellState != GridHelper.hit ? glowColor.withOpacity(0.9) : Colors.white24,
                width: ship != null && cellState != GridHelper.hit ? 2.0 : 1.0,
              ),
              color: Colors.transparent,
              boxShadow: ship != null && cellState != GridHelper.hit ? [
                BoxShadow(
                  color: glowColor.withOpacity(0.5),
                  blurRadius: 8.0,
                  spreadRadius: 1.0,
                )
              ] : null,
            ),
            child: Center(child: _getCellChild(cellState, z, x, y)),
          ),
        );
      },
    );
  }

  Color _getLayerColor(int z) {
    switch (z) {
      case 0: return Colors.red;
      case 1: return Colors.orange;
      case 2: return Colors.yellow;
      case 3: return Colors.green;
      case 4: return Colors.blue;
      case 5: return Colors.purple;
      default: return Colors.white;
    }
  }

  Widget? _getCellChild(int state, int z, int x, int y) {
    Color layerColor = _getLayerColor(z);
    
    if (state == GridHelper.miss) {
      return Container(
        width: 16, height: 16,
        decoration: BoxDecoration(color: layerColor.withOpacity(0.8), shape: BoxShape.circle),
      );
    }

    if (state == GridHelper.hit) {
      Ship3D? ship = board.getShipAt(Coordinate3D(x, y, z));
      if (ship != null) {
        int partIndex = ship.getPartIndex(Coordinate3D(x, y, z));
        Color color = ship.isSunk ? Colors.black : layerColor;
        Widget shipPart = _buildBlockyShape(ship, partIndex, color) ?? const SizedBox();
        return ship.isSunk ? shipPart : _buildFrostyDistortion(shipPart);
      }
      return Icon(Icons.close, color: layerColor, size: 36);
    }

    if (isPlayerBoard && state == GridHelper.ship) {
      Ship3D? ship = board.getShipAt(Coordinate3D(x, y, z));
      if (ship != null) {
        int partIndex = ship.getPartIndex(Coordinate3D(x, y, z));
        return _buildBlockyShape(ship, partIndex, layerColor);
      }
      return Container(color: Colors.white24);
    }
    
    return null;
  }

  Widget _buildFrostyDistortion(Widget child) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 3.0, sigmaY: 3.0),
            child: Container(color: Colors.white.withOpacity(0.25)),
          ),
          CustomPaint(painter: DistortionPainter()),
          const Center(child: Icon(Icons.close, color: Colors.redAccent, size: 28)),
        ],
      ),
    );
  }

  Widget? _buildBlockyShape(Ship3D ship, int partIndex, Color layerColor) {
    Axis3D axis = ship.orientation;
    if (axis == Axis3D.z) {
      return Container(
        width: 20, height: 20,
        color: Colors.white,
      );
    }

    double thickness;
    if (partIndex == 0) thickness = 8.0; 
    else if (partIndex == ship.length - 1) thickness = 24.0; 
    else if (partIndex % 2 == 1) thickness = 24.0; 
    else thickness = 14.0; 

    double w = axis == Axis3D.x ? double.infinity : thickness;
    double h = axis == Axis3D.y ? double.infinity : thickness;

    return Center(
      child: Container(
        width: w,
        height: h,
        color: layerColor.withOpacity(0.9),
      ),
    );
  }
}

class DistortionPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    
    final path = Path()
      ..moveTo(0, size.height * 0.2)
      ..lineTo(size.width * 0.4, size.height * 0.4)
      ..lineTo(size.width * 0.3, size.height * 0.8)
      ..lineTo(size.width * 0.7, size.height);
      
    final path2 = Path()
      ..moveTo(size.width, size.height * 0.3)
      ..lineTo(size.width * 0.6, size.height * 0.5)
      ..lineTo(size.width * 0.8, size.height * 0.9);
      
    canvas.drawPath(path, paint);
    canvas.drawPath(path2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
