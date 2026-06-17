import 'grid_helper.dart';

class Coordinate3D {
  final int x; // 0-5 (A-F)
  final int y; // 0-5 (1-6)
  final int z; // 0-5 (Colors)

  const Coordinate3D(this.x, this.y, this.z);

  factory Coordinate3D.fromIndex(int index) {
    int z = index ~/ (GridHelper.size * GridHelper.size);
    int rem = index % (GridHelper.size * GridHelper.size);
    int y = rem ~/ GridHelper.size;
    int x = rem % GridHelper.size;
    return Coordinate3D(x, y, z);
  }

  int get index => GridHelper.getIndex(x, y, z);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Coordinate3D &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          z == other.z;

  @override
  int get hashCode => x.hashCode ^ y.hashCode ^ z.hashCode;

  @override
  String toString() {
    String letter = String.fromCharCode(65 + x); // 0 -> A
    String number = (y + 1).toString();
    String color = ZLayer.values[z].name;
    return '$letter-$number-${color.toUpperCase()}';
  }
}
