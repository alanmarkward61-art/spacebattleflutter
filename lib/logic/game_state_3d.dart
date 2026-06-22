import 'package:flutter/material.dart';
import '../models/board_3d.dart';
import '../models/coordinate_3d.dart';
import '../models/grid_helper.dart';
import '../models/ship_3d.dart';
import 'audio_service.dart';

enum GamePhase { setup, playerTurn, computerTurn, gameOver }
enum AIDifficulty { easy, standard, hard }
enum ViewMode { slicer2D, global3D }

class GameState3D extends ChangeNotifier {
  Board3D playerBoard = Board3D();
  Board3D computerBoard = Board3D();
  
  GamePhase phase = GamePhase.setup;
  bool playerWon = false;
  AIDifficulty difficulty = AIDifficulty.standard;
  
  // UI State
  ZLayer activeLayer = ZLayer.red;
  bool viewingEnemy = true;
  ViewMode currentViewMode = ViewMode.slicer2D;
  Coordinate3D? activeComputerTarget;

  String get bannerText {
    if (phase == GamePhase.gameOver) return playerWon ? "YOU WIN!" : "ENEMY WINS!";
    if (phase == GamePhase.playerTurn) return "YOUR TURN";
    if (phase == GamePhase.computerTurn) {
      if (currentViewMode == ViewMode.slicer2D) return "CONFIRMING HIT...";
      return "ENEMY IS FIRING...";
    }
    return "SPACE BATTLE 3D";
  }

  Color get bannerColor {
    if (phase == GamePhase.gameOver) return playerWon ? Colors.greenAccent : Colors.redAccent;
    if (phase == GamePhase.playerTurn) return Colors.greenAccent;
    if (phase == GamePhase.computerTurn) {
      if (currentViewMode == ViewMode.slicer2D) return Colors.orangeAccent;
      return Colors.redAccent;
    }
    return Colors.white;
  }

  // Mega Bomb State
  int megaBombCharges = 2;
  bool megaBombModeActive = false;

  void setActiveLayer(ZLayer layer) {
    activeLayer = layer;
    notifyListeners();
  }

  void setDifficulty(AIDifficulty diff) {
    difficulty = diff;
    notifyListeners();
  }

  void setViewMode(ViewMode mode) {
    if (phase == GamePhase.computerTurn) return; // Lock view during animation
    currentViewMode = mode;
    notifyListeners();
  }

  void toggleViewingEnemy() {
    if (phase == GamePhase.computerTurn) return; // Lock during animation
    viewingEnemy = !viewingEnemy;
    notifyListeners();
  }

  void toggleMegaBomb() {
    if (megaBombCharges > 0 && phase == GamePhase.playerTurn) {
      megaBombModeActive = !megaBombModeActive;
      notifyListeners();
    }
  }

  void _initGame() {
    playerBoard = Board3D();
    computerBoard = Board3D();
    playerBoard.placeShipsRandomly();
    computerBoard.placeShipsRandomly();
    megaBombCharges = 2;
    megaBombModeActive = false;
    viewingEnemy = true;
    currentViewMode = ViewMode.slicer2D;
    activeComputerTarget = null;
    phase = GamePhase.playerTurn;
    notifyListeners();
  }

  void resetGame() {
    _initGame();
  }

  void fireAtComputer(Coordinate3D coord) {
    if (phase != GamePhase.playerTurn) return;

    if (megaBombModeActive) {
      _deployMegaBomb(coord);
      return;
    }
    
    int index = coord.index;
    int state = computerBoard.grid[index];
    
    if (state == GridHelper.hit || state == GridHelper.miss) return;

    if (state == GridHelper.ship) {
      computerBoard.grid[index] = GridHelper.hit;
      computerBoard.shipMap[index]?.hits++;
    } else {
      computerBoard.grid[index] = GridHelper.miss;
    }

    if (computerBoard.allShipsSunk) {
      playerWon = true;
      phase = GamePhase.gameOver;
      currentViewMode = ViewMode.global3D;
      viewingEnemy = true;
      AudioService().playWin();
    } else {
      if (state == GridHelper.ship) {
        if (computerBoard.shipMap[index]?.isSunk == true) {
          AudioService().playDestroy();
        } else {
          AudioService().playHit();
        }
      } else {
        AudioService().playMiss();
      }
      phase = GamePhase.computerTurn;
      _computerTurn();
    }
    notifyListeners();
  }

  void _deployMegaBomb(Coordinate3D coord) {
    megaBombCharges--;
    megaBombModeActive = false;
    AudioService().playProbe();
    
    bool hitAnything = false;
    bool sunkAnything = false;

    for (int x = 0; x <= 1; x++) {
      for (int y = 0; y <= 1; y++) {
        for (int z = 0; z <= 1; z++) {
          Coordinate3D c = Coordinate3D(coord.x + x, coord.y + y, coord.z + z);
          if (GridHelper.isValidCoordinate(c.x, c.y, c.z)) {
            int index = c.index;
            int state = computerBoard.grid[index];
            
            if (state != GridHelper.hit && state != GridHelper.miss) {
              if (state == GridHelper.ship) {
                computerBoard.grid[index] = GridHelper.hit;
                computerBoard.shipMap[index]?.hits++;
                hitAnything = true;
                if (computerBoard.shipMap[index]?.isSunk == true) {
                  sunkAnything = true;
                }
              } else {
                computerBoard.grid[index] = GridHelper.miss;
              }
            }
          }
        }
      }
    }

    if (computerBoard.allShipsSunk) {
      playerWon = true;
      phase = GamePhase.gameOver;
      currentViewMode = ViewMode.global3D;
      viewingEnemy = true;
      AudioService().playWin();
    } else {
      if (sunkAnything) {
        AudioService().playDestroy();
      } else if (hitAnything) {
        AudioService().playHit();
      } else {
        AudioService().playMiss();
      }
      phase = GamePhase.computerTurn;
      _computerTurn();
    }
    notifyListeners();
  }

  void _computerTurn() async {
    // Give player time to watch their own shot hit
    await Future.delayed(const Duration(milliseconds: 1500));
    
    // Switch view to player's board in Global 3D
    viewingEnemy = false;
    currentViewMode = ViewMode.global3D;
    notifyListeners();

    // Give UI time to animate
    await Future.delayed(const Duration(milliseconds: 500));
    
    int? targetIndex;
    if (difficulty == AIDifficulty.easy) {
      targetIndex = _getRandomTarget();
    } else if (difficulty == AIDifficulty.standard) {
      targetIndex = _getHuntTarget() ?? _getRandomTarget();
    } else if (difficulty == AIDifficulty.hard) {
      targetIndex = _getHuntTarget() ?? _getLatticeTarget() ?? _getRandomTarget();
    }

    if (targetIndex != null && targetIndex != -1) {
      activeComputerTarget = Coordinate3D.fromIndex(targetIndex);
      notifyListeners();

      // Pause for ominous flashing target
      await Future.delayed(const Duration(milliseconds: 1500));

      activeComputerTarget = null; // Clear flash
      _processComputerShot(targetIndex);
    }
  }

  void _processComputerShot(int index) async {
    if (playerBoard.grid[index] == GridHelper.ship) {
      playerBoard.grid[index] = GridHelper.hit;
      playerBoard.shipMap[index]?.hits++;
    } else {
      playerBoard.grid[index] = GridHelper.miss;
    }
    notifyListeners();

    if (playerBoard.allShipsSunk) {
      playerWon = false;
      phase = GamePhase.gameOver;
      currentViewMode = ViewMode.global3D;
      viewingEnemy = false;
      // You can play a defeat sound here if added to AudioService, or just silence.
      // AudioService().playDefeat();
      notifyListeners();
    } else {
      if (playerBoard.grid[index] == GridHelper.hit) {
        if (playerBoard.shipMap[index]?.isSunk == true) {
          AudioService().playDestroy();
        } else {
          AudioService().playHit();
        }
      } else {
        AudioService().playMiss();
      }
      
      // Wait to let player watch the damage
      await Future.delayed(const Duration(milliseconds: 2500));
      
      // Reset to player's turn on enemy slicer view
      viewingEnemy = true;
      currentViewMode = ViewMode.slicer2D;
      phase = GamePhase.playerTurn;
      notifyListeners();
    }
  }

  int _getRandomTarget() {
    List<int> available = [];
    for (int i = 0; i < GridHelper.totalSectors; i++) {
      if (_isValidAITarget(i)) {
        available.add(i);
      }
    }
    if (available.isEmpty) return -1;
    available.shuffle();
    return available.first;
  }

  int? _getHuntTarget() {
    // 1. Group active hits by ship
    Map<Ship3D, List<Coordinate3D>> activeShipHits = {};
    for (int i = 0; i < GridHelper.totalSectors; i++) {
      if (playerBoard.grid[i] == GridHelper.hit) {
        Coordinate3D c = Coordinate3D.fromIndex(i);
        Ship3D? ship = playerBoard.getShipAt(c);
        if (ship != null && !ship.isSunk) {
          activeShipHits.putIfAbsent(ship, () => []).add(c);
        }
      }
    }

    if (activeShipHits.isEmpty) return null;

    List<int> possibleTargets = [];
    
    for (var hits in activeShipHits.values) {
      if (hits.length == 1) {
        // Single hit: check all 6 orthogonal neighbors
        Coordinate3D h = hits.first;
        List<Coordinate3D> neighbors = [
          Coordinate3D(h.x + 1, h.y, h.z), Coordinate3D(h.x - 1, h.y, h.z),
          Coordinate3D(h.x, h.y + 1, h.z), Coordinate3D(h.x, h.y - 1, h.z),
          Coordinate3D(h.x, h.y, h.z + 1), Coordinate3D(h.x, h.y, h.z - 1),
        ];
        for (var n in neighbors) {
          if (GridHelper.isValidCoordinate(n.x, n.y, n.z) && _isValidAITarget(n.index)) {
            possibleTargets.add(n.index);
          }
        }
      } else {
        // Multiple hits: determine axis and only check the 2 ends
        bool sameX = hits.every((c) => c.x == hits.first.x);
        bool sameY = hits.every((c) => c.y == hits.first.y);
        bool sameZ = hits.every((c) => c.z == hits.first.z);
        
        if (!sameX && sameY && sameZ) {
          hits.sort((a, b) => a.x.compareTo(b.x));
          Coordinate3D minH = hits.first;
          Coordinate3D maxH = hits.last;
          _addTargetIfValid(Coordinate3D(minH.x - 1, minH.y, minH.z), possibleTargets);
          _addTargetIfValid(Coordinate3D(maxH.x + 1, maxH.y, maxH.z), possibleTargets);
        } else if (sameX && !sameY && sameZ) {
          hits.sort((a, b) => a.y.compareTo(b.y));
          Coordinate3D minH = hits.first;
          Coordinate3D maxH = hits.last;
          _addTargetIfValid(Coordinate3D(minH.x, minH.y - 1, minH.z), possibleTargets);
          _addTargetIfValid(Coordinate3D(maxH.x, maxH.y + 1, maxH.z), possibleTargets);
        } else if (sameX && sameY && !sameZ) {
          hits.sort((a, b) => a.z.compareTo(b.z));
          Coordinate3D minH = hits.first;
          Coordinate3D maxH = hits.last;
          _addTargetIfValid(Coordinate3D(minH.x, minH.y, minH.z - 1), possibleTargets);
          _addTargetIfValid(Coordinate3D(maxH.x, maxH.y, maxH.z + 1), possibleTargets);
        }
      }
    }

    if (possibleTargets.isEmpty) return null;
    possibleTargets.shuffle();
    return possibleTargets.first;
  }

  void _addTargetIfValid(Coordinate3D n, List<int> list) {
    if (GridHelper.isValidCoordinate(n.x, n.y, n.z) && _isValidAITarget(n.index)) {
      list.add(n.index);
    }
  }

  int? _getLatticeTarget() {
    List<int> availableLattice = [];
    for (int i = 0; i < GridHelper.totalSectors; i++) {
      if (_isValidAITarget(i)) {
        Coordinate3D c = Coordinate3D.fromIndex(i);
        if ((c.x + c.y + c.z) % 2 == 0) {
          availableLattice.add(i);
        }
      }
    }
    if (availableLattice.isEmpty) return null;
    availableLattice.shuffle();
    return availableLattice.first;
  }

  bool _isValidAITarget(int index) {
    if (playerBoard.grid[index] == GridHelper.hit || playerBoard.grid[index] == GridHelper.miss) {
      return false;
    }
    
    // Halo Avoidance (Hard mode only)
    if (difficulty == AIDifficulty.hard) {
      Coordinate3D targetCoord = Coordinate3D.fromIndex(index);
      for (var ship in playerBoard.ships) {
        if (ship.isSunk) {
          for (var part in ship.coordinates) {
            int dx = (targetCoord.x - part.x).abs();
            int dy = (targetCoord.y - part.y).abs();
            int dz = (targetCoord.z - part.z).abs();
            if (dx + dy + dz == 1) { // Orthogonal adjacency
              return false;
            }
          }
        }
      }
    }
    return true;
  }
}
