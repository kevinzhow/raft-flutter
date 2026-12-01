import 'dart:math' as math;

double raftCssBorderWidth(double cssWidth, double devicePixelRatio) {
  if (cssWidth <= 0) return 0;
  final device = math.max(1.0, (cssWidth * devicePixelRatio).floorToDouble());
  return device / devicePixelRatio;
}
