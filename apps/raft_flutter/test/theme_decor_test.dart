import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/theme_decor.dart';

void main() {
  RaftRecord server(Map<String, dynamic> extra) =>
      RaftRecord({'id': 's1', 'name': 'Alpha', 'plan': 'pro', ...extra});

  test('the decor shows only for a decorated theme with the switch on', () {
    expect(serverThemeDecorId(server({'theme': 'bots'})), 'bots');
    expect(
      serverThemeDecorId(server({'theme': 'bots', 'themeDecor': false})),
      isNull,
    );
    expect(serverThemeDecorId(server({'theme': 'raft'})), isNull);
    expect(serverThemeDecorId(server({'theme': 'boring'})), isNull);
    // No stored theme: the foundation, no decor.
    expect(serverThemeDecorId(RaftRecord({'id': 's1'})), isNull);
  });

  test('the strips are the Web sizes', () {
    final top = themeDecorStrip('bots', 'top');
    expect(top, isA<SvgPicture>());
    expect((top as SvgPicture).width, 190);
    expect(top.height, 48);
    final rail = themeDecorStrip('bots', 'rail');
    expect((rail as SvgPicture).width, 48);
    expect(rail.height, 112);
  });
}
