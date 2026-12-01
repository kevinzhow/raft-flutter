import 'package:flutter/painting.dart';

import 'theme.dart';

extension RaftTokenGeometry on RaftTokens {
  BorderRadius corner(String token, {required double fallback}) =>
      BorderRadius.circular(size(token, fallback: fallback));
}
