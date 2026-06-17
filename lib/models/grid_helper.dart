enum ZLayer {
  red,    // Z=0
  orange, // Z=1
  yellow, // Z=2
  green,  // Z=3
  blue,   // Z=4
  purple  // Z=5
}

class GridHelper {
  static const int size = 6;
  static const int totalSectors = size * size * size; // 216
  
  // Convert 3D (X, Y, Z) to 1D index
  static int getIndex(int x, int y, int z) {
    return x + (y * size) + (z * size * size);
  }

  static const int water = 0;
  static const int ship = 1;
  static const int miss = 2;
  static const int hit = 3;
  static const int noTouchZone = 4; // AI deduction

  static bool isValidCoordinate(int x, int y, int z) {
    return x >= 0 && x < size && y >= 0 && y < size && z >= 0 && z < size;
  }
}
