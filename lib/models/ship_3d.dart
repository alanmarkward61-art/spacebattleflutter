import 'coordinate_3d.dart';

enum ShipType3D { warship, vanguard, shuttle }
enum ShipPart { bow, mid, stern, probe }
enum Axis3D { x, y, z, none }

class Ship3D {
  final ShipType3D type;
  final List<Coordinate3D> coordinates;

  int hits = 0;

  Ship3D({required this.type, required this.coordinates});

  int get length {
    switch (type) {
      case ShipType3D.warship: return 4;
      case ShipType3D.vanguard: return 3;
      case ShipType3D.shuttle: return 2;
    }
  }

  bool get isSunk => hits >= length;

  Axis3D get orientation {
    if (coordinates.length <= 1) return Axis3D.none;
    Coordinate3D first = coordinates.first;
    Coordinate3D last = coordinates.last;
    if (first.x != last.x) return Axis3D.x;
    if (first.y != last.y) return Axis3D.y;
    if (first.z != last.z) return Axis3D.z;
    return Axis3D.none;
  }

  ShipPart getShipPart(Coordinate3D c) {
    if (coordinates.length <= 1) return ShipPart.probe;
    if (c.index == coordinates.first.index) return ShipPart.bow;
    if (c.index == coordinates.last.index) return ShipPart.stern;
    return ShipPart.mid;
  }

  int getPartIndex(Coordinate3D c) {
    for (int i = 0; i < coordinates.length; i++) {
      if (coordinates[i].index == c.index) return i;
    }
    return 0;
  }
}
