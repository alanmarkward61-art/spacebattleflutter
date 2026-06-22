import 'dart:math';
import 'coordinate_3d.dart';
import 'grid_helper.dart';
import 'ship_3d.dart';

class Board3D {
  final List<int> grid = List.filled(GridHelper.totalSectors, GridHelper.water);
  final List<Ship3D> ships = [];
  
  // Mapping of which ship is in which index
  final Map<int, Ship3D> shipMap = {};

  bool get allShipsSunk => ships.isNotEmpty && ships.every((s) => s.isSunk);

  int get sunkShipsCount => ships.where((s) => s.isSunk).length;
  
  int getTotalShips(ShipType3D type) => ships.where((s) => s.type == type).length;
  int getSunkShips(ShipType3D type) => ships.where((s) => s.type == type && s.isSunk).length;

  Ship3D? getShipAt(Coordinate3D c) => shipMap[c.index];

  bool canPlaceShip(List<Coordinate3D> coords) {
    for (var c in coords) {
      if (c.x < 0 || c.x >= GridHelper.size || 
          c.y < 0 || c.y >= GridHelper.size || 
          c.z < 0 || c.z >= GridHelper.size) {
        return false;
      }
      
      // Prevent orthogonal adjacency (No Touch Zone)
      // Check 6 adjacent blocks: up, down, left, right, forward, back
      if (_hasShipAt(c.x, c.y, c.z)) return false;
      if (_hasShipAt(c.x - 1, c.y, c.z)) return false;
      if (_hasShipAt(c.x + 1, c.y, c.z)) return false;
      if (_hasShipAt(c.x, c.y - 1, c.z)) return false;
      if (_hasShipAt(c.x, c.y + 1, c.z)) return false;
      if (_hasShipAt(c.x, c.y, c.z - 1)) return false;
      if (_hasShipAt(c.x, c.y, c.z + 1)) return false;
    }
    return true;
  }

  bool _hasShipAt(int x, int y, int z) {
    if (x < 0 || x >= GridHelper.size || 
        y < 0 || y >= GridHelper.size || 
        z < 0 || z >= GridHelper.size) {
      return false;
    }
    return grid[GridHelper.getIndex(x, y, z)] == GridHelper.ship;
  }

  void placeShip(Ship3D ship, List<Coordinate3D> coords) {
    ship.coordinates.addAll(coords);
    ships.add(ship);
    for (var c in coords) {
      grid[c.index] = GridHelper.ship;
      shipMap[c.index] = ship;
    }
  }

  void placeShipsRandomly() {
    ships.clear();
    shipMap.clear();
    grid.fillRange(0, GridHelper.totalSectors, GridHelper.water);

    final random = Random();
    
    // Fleet composition from outline
    List<ShipType3D> fleet = [
      ShipType3D.warship, ShipType3D.warship, ShipType3D.warship,
      ShipType3D.vanguard, ShipType3D.vanguard, ShipType3D.vanguard,
      ShipType3D.shuttle, ShipType3D.shuttle
    ];

    for (var type in fleet) {
      bool placed = false;
      int length = Ship3D(type: type, coordinates: []).length;
      
      while (!placed) {
        int startX = random.nextInt(GridHelper.size);
        int startY = random.nextInt(GridHelper.size);
        int startZ = random.nextInt(GridHelper.size);
        
        // Pick an axis for orientation: 0=X, 1=Y, 2=Z
        int axis = random.nextInt(3);
        
        List<Coordinate3D> coords = [];
        for (int i = 0; i < length; i++) {
          int cx = startX + (axis == 0 ? i : 0);
          int cy = startY + (axis == 1 ? i : 0);
          int cz = startZ + (axis == 2 ? i : 0);
          coords.add(Coordinate3D(cx, cy, cz));
        }

        if (canPlaceShip(coords)) {
          placeShip(Ship3D(type: type, coordinates: []), coords);
          placed = true;
        }
      }
    }
  }
}
