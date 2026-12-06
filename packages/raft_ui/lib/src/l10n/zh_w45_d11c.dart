// Raft Web v1.45 domain 11c: the Artifacts home's groups and the comment
// list. Chinese taken from packages/web/src/i18n/messages/zh-cn.ts.
const Map<String, String> zhCatalogW45D11C = {
  // apps/artifacts/ArtifactHomeGroupHeads.tsx, ArtifactDashboardList.tsx,
  // artifacts.dashboard.{group,status,settled*,empty*}.
  'Unsettled': '未定稿',
  '{count, number} settled hidden · <action>Show</action>':
      '已隐藏 {count, number} 个已定稿 · <action>显示</action>',
  '{count, number} settled shown dimmed · <action>Hide</action>':
      '已灰显 {count, number} 个已定稿 · <action>隐藏</action>',
  'No unsettled Artifacts': '没有未定稿的 Artifact',
  'No settled Artifacts': '没有已定稿的 Artifact',
  'Show settled': '显示已定稿',
  'For you': '找你的',
  'This week': '本周',
  'Last week': '上周',
  'Earlier': '更早',
  // apps/artifacts/ArtifactCommentSearchField.tsx, ArtifactCommentsPanel.tsx,
  // artifacts.comments.{search,searchEmpty}.
  'Search comments': '搜索评论',
  'No comments match': '没有匹配的评论',
  // apps/artifacts/ArtifactCommentThreadCard.tsx NewRepliesDivider,
  // artifacts.comments.newReplies (its newComments shares the dashboard's
  // English: raftTextZh at the call).
  '{count, plural, one {# new reply} other {# new replies}}':
      '新回复 {count, plural, other {#}}',
};
