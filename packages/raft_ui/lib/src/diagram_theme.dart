import 'package:mermaid_core/mermaid_core.dart' as core;

const _palette = '''
#ffffff|#0a0c10|#f5f0e8|#202a38|#141111|#f0f3f6|#57534e|#9ea7b3|#000000|#f5f3ef|hsl(0, 0%, 90%)
hsl(220, 0%, 15.0980392157%)|hsl(36.9230769231, 39.3939393939%, 68.5294117647%)
hsl(215, 27.2727272727%, 0%)|hsl(0, 0%, 75%)|hsl(220, 23.0769230769%, 0%)
hsl(66.9230769231, 39.3939393939%, 68.5294117647%)|hsl(245, 27.2727272727%, 0%)
hsl(96.9230769231, 39.3939393939%, 68.5294117647%)|hsl(275, 27.2727272727%, 0%)
hsl(126.9230769231, 39.3939393939%, 68.5294117647%)|hsl(305, 27.2727272727%, 0%)
hsl(156.9230769231, 39.3939393939%, 68.5294117647%)|hsl(335, 27.2727272727%, 0%)
hsl(186.9230769231, 39.3939393939%, 68.5294117647%)|hsl(5, 27.2727272727%, 0%)
hsl(246.9230769231, 39.3939393939%, 75%)|hsl(65, 27.2727272727%, 25%)
hsl(306.9230769231, 39.3939393939%, 68.5294117647%)|hsl(125, 27.2727272727%, 0%)
hsl(336.9230769231, 39.3939393939%, 68.5294117647%)|hsl(155, 27.2727272727%, 0%)
hsl(6.9230769231, 39.3939393939%, 68.5294117647%)|hsl(185, 27.2727272727%, 0%)
rgb(48.6363636364, 72.9545454545, 111.8636363636)|rgb(63.75, 63.75, 63.75)
rgb(55.9318181819, 48.6363636364, 111.8636363636)
rgb(87.5454545455, 48.6363636364, 111.8636363636)
rgb(111.8636363636, 48.6363636364, 104.5681818182)
rgb(111.8636363636, 48.6363636364, 72.9545454545)
rgb(111.8636363636, 55.9318181819, 48.6363636364)
rgb(83.0681818181, 88.8636363636, 38.6363636364)
rgb(176.7613636364, 173.8636363637, 208.6363636363)
rgb(48.6363636364, 111.8636363636, 55.9318181819)
rgb(48.6363636364, 111.8636363636, 87.5454545455)
rgb(48.6363636364, 104.5681818182, 111.8636363636)
hsl(36.9230769231, 39.3939393939%, 58.5294117647%)|hsl(215, 27.2727272727%, 10%)|hsl(0, 0%, 65%)
hsl(220, 23.0769230769%, 10%)|hsl(66.9230769231, 39.3939393939%, 58.5294117647%)
hsl(245, 27.2727272727%, 10%)|hsl(96.9230769231, 39.3939393939%, 58.5294117647%)
hsl(275, 27.2727272727%, 10%)|hsl(126.9230769231, 39.3939393939%, 58.5294117647%)
hsl(305, 27.2727272727%, 10%)|hsl(156.9230769231, 39.3939393939%, 58.5294117647%)
hsl(335, 27.2727272727%, 10%)|hsl(186.9230769231, 39.3939393939%, 58.5294117647%)
hsl(5, 27.2727272727%, 10%)|hsl(246.9230769231, 39.3939393939%, 65%)
hsl(65, 27.2727272727%, 35%)|hsl(306.9230769231, 39.3939393939%, 58.5294117647%)
hsl(125, 27.2727272727%, 10%)|hsl(336.9230769231, 39.3939393939%, 58.5294117647%)
hsl(155, 27.2727272727%, 10%)|hsl(6.9230769231, 39.3939393939%, 58.5294117647%)
hsl(185, 27.2727272727%, 10%)|hsl(36.9230769231, 39.3939393939%, 83.5294117647%)
hsl(215, 27.2727272727%, 7.2549019608%)|hsl(96.9230769231, 39.3939393939%, 83.5294117647%)
hsl(275, 27.2727272727%, 7.2549019608%)|hsl(-23.0769230769, 39.3939393939%, 83.5294117647%)
hsl(155, 27.2727272727%, 7.2549019608%)|hsl(156.9230769231, 39.3939393939%, 93.5294117647%)
hsl(335, 27.2727272727%, 17.2549019608%)|hsl(96.9230769231, 39.3939393939%, 73.5294117647%)
hsl(-23.0769230769, 39.3939393939%, 73.5294117647%)
hsl(156.9230769231, 39.3939393939%, 83.5294117647%)|hsl(335, 27.2727272727%, 7.2549019608%)
black|hsl(215, 27.2727272727%, 42.2549019608%)|hsl(220, 23.0769230769%, 30.0980392157%)
hsl(185, 27.2727272727%, 42.2549019608%)|hsl(-23.0769230769, 39.3939393939%, 68.5294117647%)
hsl(155, 27.2727272727%, 42.2549019608%)|hsl(-53.0769230769, 39.3939393939%, 68.5294117647%)
hsl(125, 27.2727272727%, 42.2549019608%)|hsl(275, 27.2727272727%, 42.2549019608%)
hsl(335, 27.2727272727%, 42.2549019608%)|rgb(176.6363636363, 152.1477272727, 117.8636363636)
rgb(195.9615384615, 184.1538461538, 160.5384615384)
rgb(176.6363636363, 122.7613636363, 117.8636363636)
rgb(176.6363636363, 117.8636363636, 142.3522727272)
rgb(176.6363636363, 117.8636363636, 171.7386363636)
rgb(142.3522727272, 176.6363636363, 117.8636363636)
rgb(117.8636363636, 176.6363636363, 152.1477272727)
hsl(100.9230769231, 39.3939393939%, 93.5294117647%)|hsl(279, 27.2727272727%, 17.2549019608%)
hsl(-27.0769230769, 39.3939393939%, 93.5294117647%)|hsl(151, 27.2727272727%, 17.2549019608%)
hsl(164.9230769231, 39.3939393939%, 93.5294117647%)|hsl(343, 27.2727272727%, 17.2549019608%)
#faf5ed|#252f3d|#fffaf2|#2a3442|#fffff7|#2f3947|#0f0c0c|#ebeef1|#0a0707|#e6e9ec|#050202|#e1e4e7
hsl(36.9230769231, 39.3939393939%, NaN%)|hsl(215, 27.2727272727%, NaN%)|#f2f2f2
hsl(36.9230769231, 39.3939393939%, 100%)|hsl(215, 27.2727272727%, 12.2549019608%)
hsl(36.9230769231, 39.3939393939%, 98.5294117647%)
hsl(36.9230769231, 39.3939393939%, 63.5294117647%)|hsl(0, 0%, 70%)
hsl(96.9230769231, 39.3939393939%, 63.5294117647%)
hsl(-23.0769230769, 39.3939393939%, 63.5294117647%)
hsl(156.9230769231, 39.3939393939%, 63.5294117647%)
''';

const _roles = '''
background=0,1 primaryColor=2,3 primaryTextColor=4,5 primaryBorderColor=6,7 secondaryColor=2,3
lineColor=4,5 arrowheadColor=8,9 textColor=4,5 nodeBorder=6,7 mainBkg=2,3 clusterBkg=0,1
clusterBorder=10,11 titleColor=4,5 edgeLabelBackground=0,1 cScale0=12,13 cScale1=12,13
cScale2=14,15 cScale3=16,17 cScale4=18,19 cScale5=20,21 cScale6=22,23 cScale7=24,25
cScale8=26,27 cScale9=28,29 cScale10=30,31 cScale11=32,33 cScaleInv0=34,0 cScaleInv1=34,0
cScaleInv2=35,0 cScaleInv3=36,0 cScaleInv4=37,0 cScaleInv5=38,0 cScaleInv6=39,0 cScaleInv7=40,0
cScaleInv8=41,42 cScaleInv9=43,0 cScaleInv10=44,0 cScaleInv11=45,0 cScaleLabel0=4,5
cScaleLabel1=4,5 cScaleLabel2=4,5 cScaleLabel3=4,5 cScaleLabel4=4,5 cScaleLabel5=4,5
cScaleLabel6=4,5 cScaleLabel7=4,5 cScaleLabel8=4,5 cScaleLabel9=4,5 cScaleLabel10=4,5
cScaleLabel11=4,5 cScalePeer0=46,47 cScalePeer1=46,47 cScalePeer2=48,49 cScalePeer3=50,51
cScalePeer4=52,53 cScalePeer5=54,55 cScalePeer6=56,57 cScalePeer7=58,59 cScalePeer8=60,61
cScalePeer9=62,63 cScalePeer10=64,65 cScalePeer11=66,67 pie1=2,3 pie2=2,3 pie3=0,1 pie4=68,69
pie5=68,69 pie6=10,15 pie7=70,71 pie8=72,73 pie9=74,75 pie10=76,19 pie11=77,31 pie12=78,79
pieStrokeColor=80,80 pieOuterStrokeColor=80,80 pieSectionTextColor=4,5 pieLegendTextColor=4,5
pieTitleTextColor=4,5 git0=12,81 git1=12,81 git2=14,82 git3=32,83 git4=84,85 git5=86,87
git6=18,88 git7=22,89 gitInv0=34,90 gitInv1=34,90 gitInv2=35,91 gitInv3=45,92 gitInv4=44,93
gitInv5=43,94 gitInv6=37,95 gitInv7=39,96 gitBranchLabel0=4,80 gitBranchLabel1=4,80
gitBranchLabel2=4,80 gitBranchLabel3=4,80 gitBranchLabel4=4,80 gitBranchLabel5=4,80
gitBranchLabel6=4,80 gitBranchLabel7=4,80 commitLabelColor=4,5 commitLabelBackground=2,3
tagLabelColor=4,5 tagLabelBackground=2,3 tagLabelBorder=6,7 actorBkg=2,3 actorBorder=6,7
actorTextColor=4,5 actorLineColor=6,7 signalColor=4,5 signalTextColor=4,5 labelBoxBkgColor=2,3
labelBoxBorderColor=6,7 labelTextColor=4,5 loopTextColor=4,5 noteBkgColor=2,3
noteBorderColor=6,7 noteTextColor=4,5 activationBkgColor=2,3 activationBorderColor=68,69
fillType0=2,3 fillType1=2,3 fillType2=97,98 fillType3=97,98 fillType4=99,100 fillType5=99,100
fillType6=101,102 fillType7=101,102 quadrant1Fill=2,3 quadrant2Fill=103,104
quadrant3Fill=105,106 quadrant4Fill=107,108 quadrant1TextFill=4,5 quadrant2TextFill=109,110
quadrant3TextFill=111,112 quadrant4TextFill=113,114 quadrantPointFill=115,116
quadrantPointTextFill=4,5 quadrantXAxisTextFill=4,5 quadrantYAxisTextFill=4,5
quadrantInternalBorderStrokeFill=6,7 quadrantExternalBorderStrokeFill=6,7 quadrantTitleFill=4,5
attributeBackgroundColorOdd=0,0 attributeBackgroundColorEven=117,117 rowOdd=118,119
rowEven=120,69 venn1=121,13 venn2=121,13 venn3=122,15 venn4=123,19 venn5=124,31 venn6=123,19
venn7=125,23 venn8=125,23 vennTitleTextColor=4,5 vennSetTextColor=4,5 requirementBackground=2,3
requirementBorderColor=6,7 requirementTextColor=4,5 relationColor=4,5
relationLabelBackground=2,13 relationLabelColor=4,5
''';

(Map<String, String>, Map<String, String>) _decodeRoles() {
  final p = _palette.trim().replaceAll('\n', '|').split('|');
  final light = <String, String>{};
  final dark = <String, String>{};
  for (final token in _roles.trim().split(RegExp(r'\s+'))) {
    final eq = token.indexOf('=');
    final k = token.substring(0, eq);
    final parts = token.substring(eq + 1).split(',');
    light[k] = p[int.parse(parts[0])];
    dark[k] = p[int.parse(parts[1])];
  }
  return (Map.unmodifiable(light), Map.unmodifiable(dark));
}

final _decoded = _decodeRoles();

/// Primitive values resolved by the mounted pinned Web Mermaid renderer.
abstract final class DiagramPrimitive {
  static final light = _decoded.$1;
  static final dark = _decoded.$2;
}

/// Diagram roles stay independent of the application Material color scheme.
class DiagramSemantic {
  const DiagramSemantic({required this.dark});
  final bool dark;
  core.Color color(String role) {
    final css = (dark ? DiagramPrimitive.dark : DiagramPrimitive.light)[role]!;
    final parsed = core.Color.tryParse(css);
    if (parsed != null) return parsed;
    // The actual Web 11.16 base theme emits NaN lightness for this role.
    // SVG discards it and inherits the renderer root foreground fill.
    if (role == 'quadrantPointFill' && css.contains('NaN%')) {
      return color('primaryTextColor');
    }
    throw StateError('Unsupported original diagram palette role: $role');
  }

  core.Color get background => color('background');
  core.Color get surface => color('primaryColor');
  core.Color get foreground => color('primaryTextColor');
  core.Color get border => color('primaryBorderColor');
  String get fontFamily => 'packages/raft_ui/RaftDiagramSans';
  double get fontSize => 16;
}

/// Component mapping keeps every renderer-owned semantic role explicit.
abstract final class DiagramComponentTheme {
  static core.MermaidTheme resolve(DiagramSemantic roles) => core.MermaidTheme(
    background: roles.color('background'),
    primaryColor: roles.color('primaryColor'),
    primaryTextColor: roles.color('primaryTextColor'),
    primaryBorderColor: roles.color('primaryBorderColor'),
    secondaryColor: roles.color('secondaryColor'),
    lineColor: roles.color('lineColor'),
    arrowheadColor: roles.color('arrowheadColor'),
    textColor: roles.color('textColor'),
    nodeBorder: roles.color('nodeBorder'),
    mainBkg: roles.color('mainBkg'),
    clusterBkg: roles.color('clusterBkg'),
    clusterBorder: roles.color('clusterBorder'),
    titleColor: roles.color('titleColor'),
    edgeLabelBackground: roles.color('edgeLabelBackground'),
    cScale0: roles.color('cScale0'),
    cScale1: roles.color('cScale1'),
    cScale2: roles.color('cScale2'),
    cScale3: roles.color('cScale3'),
    cScale4: roles.color('cScale4'),
    cScale5: roles.color('cScale5'),
    cScale6: roles.color('cScale6'),
    cScale7: roles.color('cScale7'),
    cScale8: roles.color('cScale8'),
    cScale9: roles.color('cScale9'),
    cScale10: roles.color('cScale10'),
    cScale11: roles.color('cScale11'),
    cScaleInv0: roles.color('cScaleInv0'),
    cScaleInv1: roles.color('cScaleInv1'),
    cScaleInv2: roles.color('cScaleInv2'),
    cScaleInv3: roles.color('cScaleInv3'),
    cScaleInv4: roles.color('cScaleInv4'),
    cScaleInv5: roles.color('cScaleInv5'),
    cScaleInv6: roles.color('cScaleInv6'),
    cScaleInv7: roles.color('cScaleInv7'),
    cScaleInv8: roles.color('cScaleInv8'),
    cScaleInv9: roles.color('cScaleInv9'),
    cScaleInv10: roles.color('cScaleInv10'),
    cScaleInv11: roles.color('cScaleInv11'),
    cScaleLabel0: roles.color('cScaleLabel0'),
    cScaleLabel1: roles.color('cScaleLabel1'),
    cScaleLabel2: roles.color('cScaleLabel2'),
    cScaleLabel3: roles.color('cScaleLabel3'),
    cScaleLabel4: roles.color('cScaleLabel4'),
    cScaleLabel5: roles.color('cScaleLabel5'),
    cScaleLabel6: roles.color('cScaleLabel6'),
    cScaleLabel7: roles.color('cScaleLabel7'),
    cScaleLabel8: roles.color('cScaleLabel8'),
    cScaleLabel9: roles.color('cScaleLabel9'),
    cScaleLabel10: roles.color('cScaleLabel10'),
    cScaleLabel11: roles.color('cScaleLabel11'),
    cScalePeer0: roles.color('cScalePeer0'),
    cScalePeer1: roles.color('cScalePeer1'),
    cScalePeer2: roles.color('cScalePeer2'),
    cScalePeer3: roles.color('cScalePeer3'),
    cScalePeer4: roles.color('cScalePeer4'),
    cScalePeer5: roles.color('cScalePeer5'),
    cScalePeer6: roles.color('cScalePeer6'),
    cScalePeer7: roles.color('cScalePeer7'),
    cScalePeer8: roles.color('cScalePeer8'),
    cScalePeer9: roles.color('cScalePeer9'),
    cScalePeer10: roles.color('cScalePeer10'),
    cScalePeer11: roles.color('cScalePeer11'),
    pie1: roles.color('pie1'),
    pie2: roles.color('pie2'),
    pie3: roles.color('pie3'),
    pie4: roles.color('pie4'),
    pie5: roles.color('pie5'),
    pie6: roles.color('pie6'),
    pie7: roles.color('pie7'),
    pie8: roles.color('pie8'),
    pie9: roles.color('pie9'),
    pie10: roles.color('pie10'),
    pie11: roles.color('pie11'),
    pie12: roles.color('pie12'),
    pieStrokeColor: roles.color('pieStrokeColor'),
    pieOuterStrokeColor: roles.color('pieOuterStrokeColor'),
    pieSectionTextColor: roles.color('pieSectionTextColor'),
    pieLegendTextColor: roles.color('pieLegendTextColor'),
    pieTitleTextColor: roles.color('pieTitleTextColor'),
    git0: roles.color('git0'),
    git1: roles.color('git1'),
    git2: roles.color('git2'),
    git3: roles.color('git3'),
    git4: roles.color('git4'),
    git5: roles.color('git5'),
    git6: roles.color('git6'),
    git7: roles.color('git7'),
    gitInv0: roles.color('gitInv0'),
    gitInv1: roles.color('gitInv1'),
    gitInv2: roles.color('gitInv2'),
    gitInv3: roles.color('gitInv3'),
    gitInv4: roles.color('gitInv4'),
    gitInv5: roles.color('gitInv5'),
    gitInv6: roles.color('gitInv6'),
    gitInv7: roles.color('gitInv7'),
    gitBranchLabel0: roles.color('gitBranchLabel0'),
    gitBranchLabel1: roles.color('gitBranchLabel1'),
    gitBranchLabel2: roles.color('gitBranchLabel2'),
    gitBranchLabel3: roles.color('gitBranchLabel3'),
    gitBranchLabel4: roles.color('gitBranchLabel4'),
    gitBranchLabel5: roles.color('gitBranchLabel5'),
    gitBranchLabel6: roles.color('gitBranchLabel6'),
    gitBranchLabel7: roles.color('gitBranchLabel7'),
    commitLabelColor: roles.color('commitLabelColor'),
    commitLabelBackground: roles.color('commitLabelBackground'),
    tagLabelColor: roles.color('tagLabelColor'),
    tagLabelBackground: roles.color('tagLabelBackground'),
    tagLabelBorder: roles.color('tagLabelBorder'),
    actorBkg: roles.color('actorBkg'),
    actorBorder: roles.color('actorBorder'),
    actorTextColor: roles.color('actorTextColor'),
    actorLineColor: roles.color('actorLineColor'),
    signalColor: roles.color('signalColor'),
    signalTextColor: roles.color('signalTextColor'),
    labelBoxBkgColor: roles.color('labelBoxBkgColor'),
    labelBoxBorderColor: roles.color('labelBoxBorderColor'),
    labelTextColor: roles.color('labelTextColor'),
    loopTextColor: roles.color('loopTextColor'),
    noteBkgColor: roles.color('noteBkgColor'),
    noteBorderColor: roles.color('noteBorderColor'),
    noteTextColor: roles.color('noteTextColor'),
    activationBkgColor: roles.color('activationBkgColor'),
    activationBorderColor: roles.color('activationBorderColor'),
    fillType0: roles.color('fillType0'),
    fillType1: roles.color('fillType1'),
    fillType2: roles.color('fillType2'),
    fillType3: roles.color('fillType3'),
    fillType4: roles.color('fillType4'),
    fillType5: roles.color('fillType5'),
    fillType6: roles.color('fillType6'),
    fillType7: roles.color('fillType7'),
    quadrant1Fill: roles.color('quadrant1Fill'),
    quadrant2Fill: roles.color('quadrant2Fill'),
    quadrant3Fill: roles.color('quadrant3Fill'),
    quadrant4Fill: roles.color('quadrant4Fill'),
    quadrant1TextFill: roles.color('quadrant1TextFill'),
    quadrant2TextFill: roles.color('quadrant2TextFill'),
    quadrant3TextFill: roles.color('quadrant3TextFill'),
    quadrant4TextFill: roles.color('quadrant4TextFill'),
    quadrantPointFill: roles.color('quadrantPointFill'),
    quadrantPointTextFill: roles.color('quadrantPointTextFill'),
    quadrantXAxisTextFill: roles.color('quadrantXAxisTextFill'),
    quadrantYAxisTextFill: roles.color('quadrantYAxisTextFill'),
    quadrantInternalBorderStrokeFill: roles.color(
      'quadrantInternalBorderStrokeFill',
    ),
    quadrantExternalBorderStrokeFill: roles.color(
      'quadrantExternalBorderStrokeFill',
    ),
    quadrantTitleFill: roles.color('quadrantTitleFill'),
    attributeBackgroundColorOdd: roles.color('attributeBackgroundColorOdd'),
    attributeBackgroundColorEven: roles.color('attributeBackgroundColorEven'),
    rowOdd: roles.color('rowOdd'),
    rowEven: roles.color('rowEven'),
    venn1: roles.color('venn1'),
    venn2: roles.color('venn2'),
    venn3: roles.color('venn3'),
    venn4: roles.color('venn4'),
    venn5: roles.color('venn5'),
    venn6: roles.color('venn6'),
    venn7: roles.color('venn7'),
    venn8: roles.color('venn8'),
    vennTitleTextColor: roles.color('vennTitleTextColor'),
    vennSetTextColor: roles.color('vennSetTextColor'),
    requirementBackground: roles.color('requirementBackground'),
    requirementBorderColor: roles.color('requirementBorderColor'),
    requirementTextColor: roles.color('requirementTextColor'),
    relationColor: roles.color('relationColor'),
    relationLabelBackground: roles.color('relationLabelBackground'),
    relationLabelColor: roles.color('relationLabelColor'),
    fontFamily: roles.fontFamily,
    fontSize: roles.fontSize,
  );
}

final _lightDiagramTheme = DiagramComponentTheme.resolve(
  const DiagramSemantic(dark: false),
);
final _darkDiagramTheme = DiagramComponentTheme.resolve(
  const DiagramSemantic(dark: true),
);

core.MermaidTheme raftMermaidTheme({required bool dark}) =>
    dark ? _darkDiagramTheme : _lightDiagramTheme;
