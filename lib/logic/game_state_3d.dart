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
      if (playerBoard.grid[i] != GridHelper.hit && playerBoard.grid[i] != GridHelper.miss) {
        available.add(i);
      }
    }
    if (available.isEmpty) return -1;
    available.shuffle();
    return available.first;
  }

  int? _getHuntTarget() {
    List<int> activeHits = [];
    for (int i = 0; i < GridHelper.totalSectors; i++) {
      if (playerBoard.grid[i] == GridHelper.hit) {
        Ship3D? ship = playerBoard.getShipAt(Coordinate3D.fromIndex(i));
        if (ship != null && !ship.isSunk) {
          activeHits.add(i);
        }
      }
    }

    if (activeHits.isEmpty) return null;

    List<int> adjacentTargets = [];
    for (int hitIndex in activeHits) {
      Coordinate3D hitCoord = Coordinate3D.fromIndex(hitIndex);
      List<Coordinate3D> neighbors = [
        Coordinate3D(hitCoord.x + 1, hitCoord.y, hitCoord.z),
        Coordinate3D(hitCoord.x - 1, hitCoord.y, hitCoord.z),
        Coordinate3D(hitCoord.x, hitCoord.y + 1, hitCoord.z),
        Coordinate3D(hitCoord.x, hitCoord.y - 1, hitCoord.z),
        Coordinate3D(hitCoord.x, hitCoord.y, hitCoord.z + 1),
        Coordinate3D(hitCoord.x, hitCoord.y, hitCoord.z - 1),
      ];

      for (var n in neighbors) {
        if (GridHelper.isValidCoordinate(n.x, n.y, n.z)) {
          int nIndex = n.index;
          if (playerBoard.grid[nIndex] != GridHelper.hit && playerBoard.grid[nIndex] != GridHelper.miss) {
            adjacentTargets.add(nIndex);
          }
        }
      }
    }

    if (adjacentTargets.isEmpty) return null;
    adjacentTargets.shuffle();
    return adjacentTargets.first;
  }

  int? _getLatticeTarget() {
    List<int> availableLattice = [];
    for (int i = 0; i < GridHelper.totalSectors; i++) {
      if (playerBoard.grid[i] != GridHelper.hit && playerBoard.grid[i] != GridHelper.miss) {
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
}
