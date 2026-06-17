import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vector_math/vector_math_64.dart' as math;
import '../models/board_3d.dart';
import '../models/grid_helper.dart';
import '../models/ship_3d.dart';
import '../models/coordinate_3d.dart';
import '../logic/game_state_3d.dart';

class Isometric3DView extends StatefulWidget {
  final Board3D board;
  final bool isPlayerBoard;

  const Isometric3DView({
    Key? key, 
    required this.board, 
    required this.isPlayerBoard,
  }) : super(key: key);

  @override
  State<Isometric3DView> createState() => _Isometric3DViewState();
}

class _Isometric3DViewState extends State<Isometric3DView> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    GameState3D gameState = Provider.of<GameState3D>(context);
    Coordinate3D? target = gameState.activeComputerTarget;

    return Center(
      child: Transform.translate(
        offset: const Offset(-37.5, 125.0),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // 1. Draw the layers first
            ...List.generate(6, (z) {
              return Transform.translate(
                offset: Offset(z * 15.0, -z * 50.0), 
                child: Transform(
                  transform: math.Matrix4.identity()
                    ..setEntry(3, 2, 0.001) // perspective
                    ..rotateX(1.0) // lay flat
                    ..rotateZ(-0.5), // isometric rotation
                  alignment: Alignment.center,
                  child: _buildLayer(z, target),
                ),
              );
            }),
            // 2. Overlay the 3D connection pillars on top
            Positioned.fill(
              child: CustomPaint(
                painter: PillarPainter(widget.board, widget.isPlayerBoard),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLayer(int z, Coordinate3D? target) {
    Widget grid = Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        border: Border.all(color: _getLayerColor(z).withOpacity(0.8), width: 2),
        color: _getLayerColor(z).withOpacity(0.05),
        boxShadow: [
          BoxShadow(
            color: _getLayerColor(z).withOpacity(0.2),
            blurRadius: 10,
            spreadRadius: 2,
          )
        ],
      ),
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: GridHelper.size,
        ),
        itemCount: 36,
        itemBuilder: (context, index) {
          int x = index % GridHelper.size;
          int y = index ~/ GridHelper.size;
          int state = widget.board.grid[GridHelper.getIndex(x, y, z)];
          
          Ship3D? ship;
          if ((widget.isPlayerBoard && state == GridHelper.ship) || state == GridHelper.hit) {
            ship = widget.board.getShipAt(Coordinate3D(x, y, z));
          }
          
          bool isZ = ship?.orientation == Axis3D.z;
          Color glowColor = isZ ? Colors.white : _getLayerColor(z);
          bool isTarget = target != null && target.x == x && target.y == y && target.z == z;

          Widget cellContent = Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: ship != null && state != GridHelper.hit ? glowColor.withOpacity(0.9) : Colors.white.withOpacity(0.1),
                width: ship != null && state != GridHelper.hit ? 2.0 : 1.0,
              ),
              color: Colors.transparent,
              boxShadow: ship != null && state != GridHelper.hit ? [
                BoxShadow(
                  color: glowColor.withOpacity(0.5),
                  blurRadius: 8.0,
                  spreadRadius: 1.0,
                )
              ] : null,
            ),
            child: _getCellContent(state, z, x, y),
          );

          if (isTarget) {
            return AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    cellContent,
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.orangeAccent.withOpacity(0.6 * _pulseController.value),
                        border: Border.all(color: Colors.yellowAccent, width: 3.0 * _pulseController.value),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orangeAccent.withOpacity(0.8 * _pulseController.value),
                            blurRadius: 15,
                            spreadRadius: 5,
                          )
                        ]
                      ),
                    ),
                  ],
                );
              },
            );
          }

          return cellContent;
        },
      ),
    );

    if (z == 5) {
      grid = Stack(
        clipBehavior: Clip.none,
        children: [
          grid,
          for (int i = 0; i < 6; i++)
            Positioned(
              top: -25, // Moved back to Top Edge (Back-Left in 3D projection) so it's clear of overlapping slices
              left: i * (200 / 6) + (200 / 12) - 5,
              child: Text(String.fromCharCode(65 + i), style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            ),
          for (int i = 0; i < 6; i++)
            Positioned(
              left: 205, // Right Edge (Back-Right in 3D projection)
              top: i * (200 / 6) + (200 / 12) - 8,
              child: Text((i + 1).toString(), style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            ),
        ],
      );
    }

    return grid;
  }

  Widget? _getCellContent(int state, int z, int x, int y) {
    Color layerColor = _getLayerColor(z);
    
    if (state == GridHelper.miss) {
      return Center(
        child: Container(
          width: 12, height: 12,
          decoration: BoxDecoration(color: layerColor.withOpacity(0.8), shape: BoxShape.circle),
        ),
      );
    }
    
    if (state == GridHelper.hit) {
      Ship3D? ship = widget.board.getShipAt(Coordinate3D(x, y, z));
      if (ship != null) {
        int partIndex = ship.getPartIndex(Coordinate3D(x, y, z));
        Color color = ship.isSunk ? Colors.black : layerColor;
        Widget? shipPart = _buildBlockyShape(ship, partIndex, color);
        if (shipPart != null) {
          return ship.isSunk ? shipPart : _buildFrostyDistortion(shipPart);
        }
      }
      return Center(child: Icon(Icons.close, color: layerColor, size: 24));
    }
    
    if (widget.isPlayerBoard && state == GridHelper.ship) {
      Ship3D? ship = widget.board.getShipAt(Coordinate3D(x, y, z));
      if (ship != null) {
        int partIndex = ship.getPartIndex(Coordinate3D(x, y, z));
        return _buildBlockyShape(ship, partIndex, layerColor);
      }
      return Container(color: layerColor.withOpacity(0.4));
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
          const Center(child: Icon(Icons.close, color: Colors.redAccent, size: 24)),
        ],
      ),
    );
  }

  Widget? _buildBlockyShape(Ship3D ship, int partIndex, Color layerColor) {
    Axis3D axis = ship.orientation;
    if (axis == Axis3D.z) {
      return null;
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

class PillarPainter extends CustomPainter {
  final Board3D board;
  final bool isPlayerBoard;
  
  PillarPainter(this.board, this.isPlayerBoard);

  @override
  void paint(Canvas canvas, Size size) {
    for (var ship in board.ships) {
      if (ship.orientation == Axis3D.z && ship.coordinates.length > 1) {
        
        int zDir = (ship.coordinates.last.z - ship.coordinates.first.z).sign;
        Offset fullStep = Offset(15.0 * zDir, -50.0 * zDir);
        Offset halfStep = fullStep / 2.0;

        for (int i = 0; i < ship.coordinates.length; i++) {
          Coordinate3D c = ship.coordinates[i];
          bool isHit = board.grid[c.index] == GridHelper.hit;
          
          if (!isPlayerBoard && !isHit) continue; // Hide unrevealed enemy blocks
          
          Offset pos = _getProjectedPosition(c.x, c.y, c.z);
          Offset centerOffset = Offset(size.width / 2, size.height / 2);
          pos += centerOffset;
          
          Offset startPos = pos;
          Offset endPos = pos;

          if (i == 0) {
            endPos = pos + halfStep;
          } else if (i == ship.coordinates.length - 1) {
            startPos = pos - halfStep;
          } else {
            startPos = pos - halfStep;
            endPos = pos + halfStep;
          }

          int partIndex = ship.getPartIndex(c);
          double thickness;
          if (partIndex == 0) thickness = 8.0; 
          else if (partIndex == ship.length - 1) thickness = 24.0; 
          else if (partIndex % 2 == 1) thickness = 24.0; 
          else thickness = 14.0; 

          final paint = Paint()
            ..color = ship.isSunk ? Colors.black.withOpacity(0.8) : (isHit ? Colors.redAccent.withOpacity(0.55) : Colors.white.withOpacity(0.35)) 
            ..strokeWidth = thickness
            ..strokeCap = StrokeCap.butt; // Prevents overlap entirely!
            
          canvas.drawLine(startPos, endPos, paint);
        }
      }
    }
  }

  Offset _getProjectedPosition(int x, int y, int z) {
    double localX = x * (200 / 6) + (200 / 12) - 100;
    double localY = y * (200 / 6) + (200 / 12) - 100;
    
    math.Vector3 v = math.Vector3(localX, localY, 0);
    
    math.Matrix4 m = math.Matrix4.identity()
      ..setEntry(3, 2, 0.001)
      ..rotateX(1.0)
      ..rotateZ(-0.5);
      
    v = m.perspectiveTransform(v);
    
    double shiftX = z * 15.0;
    double shiftY = -z * 50.0;
    
    return Offset(v.x + shiftX, v.y + shiftY);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
