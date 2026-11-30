// Artwork palette is avatar-specific source data, independent of theme tokens.
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

@immutable
class RaftPixelAvatarData {
  const RaftPixelAvatarData(this.background, this.rows);
  final String background;
  final List<String> rows;
}

const raftPixelAvatarPalette = <String, String>{
  '_': 'transparent',
  'K': '#141111',
  'W': '#FFFFFF',
  'P': '#FE7DA8',
  'O': '#F8A16F',
  'Y': '#FFD440',
  'L': '#A9D877',
  'C': '#27CCF3',
  'V': '#BBAFE6',
  'B': '#576574',
  'R': '#F97264',
  'G': '#9DCAAA',
  'D': '#B07A4E',
};

const _presetData = '''
robot|#27CCF3|_KKKKKK_KCKWWKCKKWKWWKWKKKKKKKKK_KWKKWK__KKKKKK__KK__KK__KK__KK_
antenna|#FFD440|___RR______KK____KKKKKK_KWWWWWWKKWKWWKWKKWWWWWWKKWWKKWWK_KKKKKK_
visor|#FE7DA8|_KKKKKK_KWWWWWWKKKKKKKKKKCWCCCCKKKKKKKKKKWWWWWWKKWKWWKWK_KKKKKK_
drone|#27CCF3|KKK__KKK_K____K__KKKKKK_KOOOOOOKKOKOOKOKKOOOOOOK_KKKKKK_________
tv|#F8A16F|_K____K___K__K__KKKKKKKKKCCCCCCKKCKCCKCKKCCKKCCKKKKKKKKK_K____K_
led|#A9D877|_KKKKKK_KBBBBBBKKBCBBCBKKBCBBCBKKBBBBBBKKBBWWBBK_KKKKKK__KK__KK_
catbot|#BBAFE6|K______KKPK__KPKKKKKKKKKKWWWWWWKKWKWWKWKKWWWWWWKKWWKKWWK_KKKKKK_
boxbot|#F97264|_________KKKKKK__KWWWWK_BKCWWCKBBKWWWWKB_KWKKWK__KWWWWK__KKKKKK_
cat|#FFD440|K______KKK____KKKYKYYKYKKYYYYYYKKYKYYKYK_KYYYYK___KYYK_____KK___
dog|#27CCF3|__KKKK__KKWWWWKKKDWWWWDKKDKWWKDKKDWWWWDK_KWKKWK___KWWK_____KK___
fox|#27CCF3|K______KKOK__KOKKOOKKOOKKOKOOKOKKWOOOOWK_KWWWWK___KWWK_____KK___
frog|#BBAFE6|_KK__KK_KWWKKWWKKWKLLKWKKLLLLLLKKLKKKKLKKLLLLLLK_KLLLLK___KKKK__
bunny|#27CCF3|KWK__KWKKPK__KPKKPKKKKPKKWWWWWWKKWKWWKWKKWWPPWWK_KWWWWK___KKKK__
bear|#A9D877|KK____KKKDKKKKDKKDDDDDDKKDKDDKDKKDWWWWDKKDWKKWDK_KDDDDK___KKKK__
penguin|#27CCF3|__KKKK___KKKKKK_KKWWWWKKKWKWWKWKKWWOOWWKKKWWWWKK_KWWWWK___OKKO__
owl|#576574|KK____KKKDKKKKDKKWWDDWWKKWKDDKWKKDDYYDDKKDDDDDDK_KDDDDK___KKKK__
alien|#A9D877|_KKKKKK_KGGGGGGKKGKKKKGKKGGGGGGK_KGGGGK___KGGK____KGGK___KK__KK_
star|#FFD440|___KK______KK___KKKKKKKK_KYYYYK___KYYK___KYKKYK_KYK__KYKKK____KK
rocket|#576574|___KK_____KRRK____KWWK____KCCK____KWWK___KKWWKK_KRKWWKRKKK_OO_KK
planet|#BBAFE6|__________KKKK___KOOWOK_KYYYYYYKKKOOOOKK_KOOOOK___KKKK__________
moon|#576574|__KKK____KYYK_Y_KYYK____KYYK____KYYK___KKYYYKKYK_KYYYYK___KKKK__
ufo|#BBAFE6|__________KKKK___KCWCCK_KKKKKKKKKWYWWYWK_KKKKKK___YYYY___YYYYYY_
astronaut|#F8A16F|__KKKK___KWWWWK_KWKKKKWKKWKCCKWKKWKKKKWKKWWWWWWK_KKKKKK_KWWRRWWK
satellite|#BBAFE6|___K________K___KKKKKKKKKCKWWKCKKCKWWKCKKKKKKKKK___KK___________
bell|#576574|___KK_____KYYK___KYYYYK__KYYYYK__KYYYYK_KYYYYYYKKKKKKKKK___KK___
terminal|#FE7DA8|________KKKKKKKKKRYLWWWKKKKKKKKKKLKKKKKKKKLKKKKKKLKKLLKKKKKKKKKK
bulb|#BBAFE6|__KKKK___KYYYYK_KYWYYYYKKYYYYYYK_KYYYYK___KYYK____KKKK____KBBK__
magnifier|#FFD440|_KKKK___KWCCCK__KCCCCK__KCCCCK___KKKKK______KDK______KDK______KK
pencil|#27CCF3|_____KK_____KPPK___KWWK___KYYK___KYYK___KDDK____KDK_____KK______
plane|#27CCF3|______KK____KKWK__KKWWWKKKWWWWKK_KKWWKWK___KKKWK____KWK______K__
clipboard|#F8A16F|__KKKK__KKKBBKKKKWWWWWWKKLWKKKWKKWWWWWWKKLWKKKWKKWWWWWWKKKKKKKKK
floppy|#FFD440|KKKKKKK_KBWWKWBKKBWWKWBKKBBBBBBKKBWWWWBKKBWKKKBKKBWWWWBKKKKKKKKK
onigiri|#A9D877|___KK_____KWWK____KWWK___KWWWWK__KWWWWK_KWKKKKWKKWKKKKWKKKKKKKKK
donut|#27CCF3|__KKKK___KPYPPK_KPPPPCPKKPWKKPPKKPPKKPYKKCPPPPPK_KPPWPK___KKKK__
icecream|#27CCF3|__KKKK___KPPWPK_KPPPPPPKKPPPPPPKKKKKKKKK_KDKDDK___KDDK_____KK___
strawberry|#BBAFE6|___KK____KKLLKK_KRLLLLRKKRYRRYRKKRRRRRRK_KYRRYK___KRRK_____KK___
pizza|#27CCF3|KKKKKKKKKDDDDDDKKYYRYYYK_KRYYRK__KYYYYK___KRYK____KYYK_____KK___
egg|#FE7DA8|__________KKK____KWWWKK_KWWYYWWKKWWYOWWK_KWWWWWK__KKKKK_________
cookie|#F8A16F|__KKKK___KDDDDK_KDKDDDDKKDDDDKDKKDDKDDDKKDDDDDKK_KDKDDK___KKKK__
cupcake|#FFD440|___KK_____KRRK___KPPPPK_KPPWPPPKKKKKKKKK_KDKDKK__KDKDKK___KKKK__
crown|#FFD440|_________K_KK_K__KKKKKK__KYYYYK__KYYYYK_KKKKKKKKKYYYYYYKKKKKKKKK
diamond|#27CCF3|___KK_____KCCK___KCWCCK_KCWCCCCKKCCCCCCK_KCCCCK___KCCK_____KK___
heart|#FE7DA8|_________KK__KK_KRRKKRRKKRRRRRRKKRRRRRRK_KRRRRK___KRRK_____KK___
sword|#BBAFE6|___KK_____KWCK____KWCK___KKWCKK_KYYYYYYK_KKDDKK___KDDK____KYYK__
shield|#576574|KKKKKKKKKCCYYCCKKCCYYCCKKYYYYYYKKCCYYCCK_KCYYCK___KYYK_____KK___
potion|#BBAFE6|__KKKK____KDDK____KWWK___KWWWWK_KLLLLLLKKWLLLLLKKLLLWLLK_KKKKKK_
key|#BBAFE6|_________KKK____KYYYKKKKKYKYYYYKKYYYKYYK_KKK_KKK________________
chest|#27CCF3|_________KKKKKK_KDDDDDDKKKKYYKKKKDDYYDDKKDDDDDDKKDDDDDDKKKKKKKKK
sun|#F97264|_K_KK_K_K_KYYK_K_KYYYYK_KYYYYYYKKYYYYYYK_KYYYYK_K_KYYK_K_K_KK_K_
cloud|#27CCF3|__________KK_____KWWKK__KWWWWWK_KWWWWWWKKWWWWWWK_KKKKKK_________
bolt|#576574|___KKKK___KYYK___KYYK___KYYYYYK__KKYYK____KYK____KYK_____KK_____
umbrella|#27CCF3|___KK____KKRRKK_KRRWRRRKKKKKKKKK____K_______K_____K_K______K____
rainbow|#27CCF3|__________KKKK___KRRRRK_KRYYYYRKKRYKKYRKKRY__YRKKKK__KKK________
snowman|#27CCF3|__KKKK____KKKK__KKKKKKKKKWWWWWWKKWKWWKWKKWWOWWWKKRRRRRRK_KKKKKK_
raincloud|#576574|__KK_____KWWKK__KWWWWWK_KWWWWWWK_KKKKKK__C_C_C__C_C_C____C_C_C__
partlysunny|#27CCF3|___KKKK___KYYYYK_KKKYYYKKWWWKYYKKWWWWKKKKWWWWWWK_KKKKKK_________
tree|#A9D877|___KK_____KGGK___KGGGGK_KGGGGGGKKGGGGGGK_KKGGKK___KOOK_____KK___
mushroom|#FE7DA8|__KKKK___KRWWRK_KRRWWRRKKRRRRRRK_KKKKKK___KWWK____KWWK___KKKKKK_
cactus|#FFD440|___KK_____KLLKK__KKLLKLKKLKLLLLKKLLLLKK__KKLLK___KOOOOK___KKKK__
tulip|#A9D877|_K_KK_K_KPKPPKPKKPPPPPPK_KPPPPK___KLLK__KLKLLKLK_KLLLLK___KKKK__
sunflower|#27CCF3|_K_KK_K_KYKYYKYK_KYDDYK_KYDDDDYKKYDDDDYK_KYDDYK_KYKYYKYK_K_KK_K_
pine|#BBAFE6|___KK_____KGGK___KGGGGK___KGGK___KGGGGK_KGGGGGGKKKKDDKKK___KK___
leaf|#27CCF3|_____KKK___KKOOK__KOOOOK_KOOOKOK_KOOKOK__KOKOK___KKKK___K_______
sprout|#27CCF3|KK____KKKLK__KLKKLLKKLLK_KKLLKK___KLLK___KKKKKK__KOOOOK___KKKK__
ghost|#BBAFE6|__KKKK___KWWWWK_KWKWWKWKKWWWWWWKKWWWWWWKKWWKKWWKKWKWWKWKK_K__K_K
skull|#F8A16F|_KKKKKK_KWWWWWWKKWKWWKWKKWWWWWWK_KWWWWK__KWKWKK___KKKK_____KK___
eye|#BBAFE6|__________KKKK___KWWWWK_KWWKKWWKKWWKKWWK_KWWWWK___KKKK__________
flame|#F8A16F|___K______KRK_____KRKK___KORRRK__KOORRK_KYOOORK_KYYOOK___KKKK___
pumpkin|#BBAFE6|___KK______KLK___KKKKKK_KOOOOOOKKOKOOKOKKOOOOOOKKOKKKKOK_KKKKKK_
bat|#F8A16F|________K_K__K_KKKKKKKKKKKWKKWKKKKKKKKKKK_KKKK_K___KK___________
wizard|#BBAFE6|___KK______KBK____KBBK____KYBBK__KBBBBK__KBBBYK_KBBBBBBKKKKKKKKK
spider|#FE7DA8|___KK______KK___K_KKKK_K_KKKKKK_KKWKKWKK_KKKKKK_K_KKKK_KK______K
finch|#D7F3FB|__KKKK___KCCCCK_KCWCCWCKKCKCCKCKKCCOOCCK_KCCCCK__KCKKCK___K__K__
mug|#F8EEDF|___KK_____K__K__KKKKKK__KDDDDKKKKWDDKK_KKDDDDKKKKDKKDK___KKKKK__
ottie|#DDEFF2|_KK__KK_KDDKKDDKKDDDDDDKKDKDDKDKKWWWWWWKKWWKKWWK_KWWWWK___KKKK__
''';

final raftPixelAvatarPresets = Map<String, RaftPixelAvatarData>.unmodifiable({
  for (final line in _presetData.trim().split('\n'))
    if (line.split('|') case [final k, final bg, final g])
      k: RaftPixelAvatarData(
        bg,
        List<String>.unmodifiable([
          for (var i = 0; i < 64; i += 8) g.substring(i, i + 8),
        ]),
      ),
});

const _seriesData = '''
bots:robot,antenna,visor,drone,tv,led,catbot,boxbot
critters:cat,dog,fox,frog,bunny,bear,penguin,owl
space:alien,star,rocket,planet,moon,ufo,astronaut,satellite
desk:bell,terminal,bulb,magnifier,pencil,plane,clipboard,floppy
food:onigiri,donut,icecream,strawberry,pizza,egg,cookie,cupcake
quest:crown,diamond,heart,sword,shield,potion,key,chest
weather:sun,cloud,bolt,umbrella,rainbow,snowman,raincloud,partlysunny
plants:tree,mushroom,cactus,tulip,sunflower,pine,leaf,sprout
spooky:ghost,skull,eye,flame,pumpkin,bat,wizard,spider
''';

final raftPixelAvatarSeries = List<(String, List<String>)>.unmodifiable([
  for (final line in _seriesData.trim().split('\n'))
    if (line.split(':') case [final name, final items])
      (name, List<String>.unmodifiable(items.split(','))),
]);

const raftReservedPixelAvatarKeys = <String>['finch', 'mug', 'ottie'];
const raftDefaultPixelAvatarKey = 'robot';

/// The reserved key every personal assistant carries (`pixel:ottie`).
const raftOttieAvatarKey = 'ottie';

/// Matches JavaScript UTF-16 hashString + mulberry32, including overflow.
/// A key this build does not know draws the default avatar, never nothing.
RaftPixelAvatarData raftPixelAvatarData(String key) {
  if (!key.startsWith('random:')) {
    return raftPixelAvatarPresets[key] ??
        raftPixelAvatarPresets[raftDefaultPixelAvatarKey]!;
  }
  const mask = 0xffffffff;
  var hash = 0;
  for (final unit in key.substring(7).codeUnits) {
    hash = (hash * 31 + unit) & mask;
  }
  double random() {
    hash = (hash + 0x6d2b79f5) & mask;
    var value = ((hash ^ (hash >>> 15)) * (1 | hash)) & mask;
    value =
        ((value + (((value ^ (value >>> 7)) * (61 | value)) & mask)) ^ value) &
        mask;
    return ((value ^ (value >>> 14)) & mask) / 4294967296;
  }

  final c = raftPixelAvatarPalette;
  final schemes = <(String, String)>[
    (c['C']!, 'K'),
    (c['Y']!, 'K'),
    (c['L']!, 'K'),
    (c['P']!, 'W'),
    (c['V']!, 'K'),
    ('#1E1E1C', 'C'),
    ('#1E1E1C', 'G'),
    ('#1E1E1C', 'P'),
    ('#1E1E1C', 'Y'),
    ('#1E1E1C', 'V'),
    (c['O']!, 'K'),
    (c['C']!, 'W'),
  ];
  final scheme = schemes[(random() * schemes.length).floor()];
  final rows = <String>[
    for (var y = 0; y < 8; y++)
      (() {
        final left = List.generate(4, (_) => random() < .45 ? scheme.$2 : '_');
        return [...left, ...left.reversed].join();
      })(),
  ];
  return RaftPixelAvatarData(scheme.$1, List.unmodifiable(rows));
}

Color raftPixelAvatarColor(String value) =>
    Color(0xff000000 | int.parse(value.substring(1), radix: 16));
