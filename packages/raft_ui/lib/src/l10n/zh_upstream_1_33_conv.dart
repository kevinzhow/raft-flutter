// Web v1.33.1 zh-CN copy for the channel-conversion strip above the timeline
// and the channel actions beside it, taken verbatim from
// packages/web/src/i18n/messages/zh-cn.ts at v1.33.1-source.1 (da842d091):
// `channel.conversionStrip.*` (lines 420-439) and the `channel.edit.*` titles
// v1.33 added (lines 395-416).
//
// ICU plural arms are written out as one key each, the way
// zh_agent_migration_panel.dart does: Chinese has no plural, so both arms of
// `channel.edit.convertUploadsInFlight` take the catalog's `other` wording.
// Keys whose English already lives in another zh_*.dart file are not repeated
// here (packages/raft_ui/test/zh_catalog_files_test.dart).
const Map<String, String> zhCatalogUpstream133Conv = {
  // channel.conversionStrip.title
  "Connecting with people outside…": "正在连接外部…",
  // channel.conversionStrip.description
  "Existing messages, files, and members stay. A channel with a long history can take a few minutes.":
      "现有的消息、文件和成员都会保留。历史较长的频道可能需要几分钟。",
  // channel.conversionStrip.steps
  "Steps": "步骤",
  // channel.conversionStrip.stepLabel
  "{step}, {state}": "{step}，{state}",
  // channel.conversionStrip.step.prepare / .prepareCurrent
  "Prepare the channel": "准备频道",
  "Preparing the channel…": "正在准备频道",
  // channel.conversionStrip.step.preserve / .preserveCurrent
  "Preserve messages, files, threads, and tasks": "保留消息、文件、消息列和任务",
  "Preserving messages, files, threads, and tasks…": "正在保留消息、文件、消息列和任务",
  // channel.conversionStrip.step.verify / .verifyCurrent
  "Verify history": "验证历史",
  "Verifying history…": "正在验证历史",
  // channel.conversionStrip.step.access / .accessCurrent
  "Update server access": "更新服务器权限",
  "Updating server access…": "正在更新服务器权限",
  // channel.conversionStrip.step.doneCurrent ("Done" is already in the catalog)
  "Finishing up…": "正在完成",
  // channel.conversionStrip.cancel / .cancelTitle / .cancelBody / .keepConnecting
  "Cancel connecting": "取消连接",
  "Cancel connecting?": "取消连接？",
  "#{name} goes back to how it was before.": "#{name} 将恢复到连接前的样子。",
  "Keep connecting": "继续连接",
  // channel.conversionStrip.failed
  "Couldn't finish connecting outside. {error}": "未能完成外部连接。{error}",
  // channel.edit.convertUploadsInFlight, both plural arms
  "One attachment is still uploading. Wait for the upload to finish or cancel it in the channel, then retry.":
      "1 个附件仍在上传。请在频道中等待上传完成或取消上传，然后重试。",
  "{count} attachments are still uploading. Wait for the upload to finish or cancel it in the channel, then retry.":
      "{count} 个附件仍在上传。请在频道中等待上传完成或取消上传，然后重试。",
  // agent.detail.editProfile.discardTitle, the title the unsaved prompt takes
  // when it has nothing to save (ChannelOverflowMenu.tsx:489).
  "Discard changes?": "放弃更改？",
  // channel.edit.deleteChannelTitle / .hideAllTitle / .leaveChannelTitle /
  // .restoreAllTitle ("Archive channel?" is in zh_upstream_1_33_foundation.dart)
  "Delete channel?": "删除频道？",
  "Hide #all?": "隐藏 #all？",
  "Leave channel?": "离开频道？",
  "Restore #all?": "恢复 #all？",
};
