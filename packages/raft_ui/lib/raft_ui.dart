library;

export 'src/anchored_popup.dart'
    show RaftAnchoredPopup, captureRaftPopoverThemes;
export 'src/popover_anchor.dart' show RaftPopoverAnchor;

export 'src/theme.dart';
export 'src/text_scaling.dart';
export 'src/large_content_viewer.dart';
export 'src/system_inset.dart';
export 'src/status_bar.dart';
export 'src/desktop_title_bar.dart';
export 'src/workspace_top_bar.dart';
export 'src/components.dart';
export 'src/composer_paste.dart' show RaftPasteAttachmentsIntent;

export 'src/task.dart';
export 'src/task_surface.dart';
export 'src/inline_badge_editor.dart';
export 'src/flex_shrink_row.dart';
export 'src/follow_newest_list.dart';
export 'src/agent_subagents.dart';
export 'src/agent_info_list.dart' show RaftInfoList;
export 'src/resource_rows.dart';
export 'src/activity_scope.dart';
export 'src/activity_filter_bar.dart';
export 'src/search_result_surface.dart';
export 'src/kbd.dart';
export 'src/label.dart' show RaftLabel;
export 'src/search_input.dart';
export 'src/shortcut_platform.dart';
export 'src/form_dialog.dart';

export 'src/collapsible.dart';
export 'src/viewport_breakpoints.dart';
export 'src/interaction.dart';
export 'src/focus_visible.dart' show RaftFocusVisible;
export 'src/secret_view.dart';
export 'src/attachment_card.dart';
export 'src/raft/file_preview.dart';

export 'src/adaptive_workspace.dart';
export 'src/panel_edge.dart';
export 'src/side_panel_frame.dart';
export 'src/localization.dart';
export 'src/message_body.dart';
export 'src/markdown_quote_links.dart';
export 'src/qualified_task_reference.dart'
    show
        raftDmPeerPattern,
        raftQualifiedTaskPattern,
        raftQualifiedTaskReferences,
        raftReferenceNamePattern,
        raftTaskReferenceSeparator;
export 'src/message_card.dart';
export 'src/math_formula.dart';
export 'src/raft_underline.dart';
export 'src/font_warm_up.dart';
export 'src/idle_work.dart';
export 'src/lru_cache.dart';
export 'src/message_reference_chip.dart';
export 'src/comment_card.dart';
export 'src/action_card.dart';
export 'src/message_export.dart';
export 'src/forwarded_bundle.dart';
export 'src/composer_suggestions.dart';
export 'src/composer_send_key.dart';

export 'src/attachment_comment_ref.dart';
export 'src/attachment_comment_scope.dart';
export 'src/document_preview.dart';
export 'src/markdown_outline.dart';
export 'src/preview_unavailable.dart';
export 'src/markdown_blocks.dart' show raftSplitMarkdownBlocks;
export 'src/html_preview.dart';
export 'src/html_region_geometry.dart';
export 'src/html_region_comments.dart';
export 'src/html_region_native_types.dart';
export 'src/native_surface_occlusion.dart' show RaftNativeSurfaceOcclusion;
export 'src/raft_selectable_paragraph.dart' show RaftSelectableParagraph;
export 'src/raft_selection_area.dart'
    show RaftSelectionArea, RaftSelectionChangedNotification;
export 'src/text_selection_toolbar.dart';
export 'src/thread_replies.dart';
export 'src/add_members_dialog_view.dart';
export 'src/context_menu_content.dart';
export 'src/channel_joint_section_view.dart';
export 'src/channel_slack_field.dart';
export 'src/emoji_picker.dart';
export 'src/message_context_menu.dart';
export 'src/composer_pending_mentions.dart';
export 'src/forward_composer.dart';
export 'src/forward_desktop_dialog.dart';
export 'src/channel_footer.dart';
export 'src/lounge_avatar.dart';
export 'src/attachment_comments.dart';

export 'src/design_primitives.dart';
export 'src/menu_action_row.dart';
export 'src/menu_popup_backend.dart';
export 'src/choice_dialog.dart';
export 'src/raft/raft.dart';
export 'src/recipe_surface.dart';
export 'src/dialog_surface.dart';
export 'src/control_typography.dart';
export 'src/indicators.dart';
export 'src/working_agents.dart';
export 'src/agent_typing_line.dart';
export 'src/form_controls.dart';
export 'src/list_items.dart';
export 'src/list_page_parts.dart';
export 'src/picker_trigger_button.dart';
export 'src/radio_group.dart';
export 'src/toggle_group.dart';
export 'src/select_field.dart';
export 'src/steps.dart';
export 'src/overlays/dialog.dart';
export 'src/recipes/button_variants.g.dart'
    show RaftButtonRecipeVariant, RaftButtonRecipeSize;

export 'src/icons.dart';
export 'src/recipes/choice_list.g.dart' show RaftChoiceListRecipe;
export 'src/recipes/panel_toggle_action.g.dart'
    show RaftPanelToggleActionRecipe;
export 'src/brand.dart';
export 'src/auth_account_link.dart';
export 'src/auth_legal_page.dart';
export 'src/auth_second_factor_page.dart';
export 'src/auth_second_factor_recovery_page.dart';
export 'src/auth_page.dart';
export 'src/keyboard_reveal.dart';
export 'src/root_error_fallback.dart';
export 'src/server_access_denied.dart';
export 'src/archived_channels_section.dart';
export 'src/orphaned_joint_channels_section.dart';
export 'src/danger_action_row.dart';
export 'src/archived_agents_section.dart';
export 'src/agent_archive_dialog.dart';
export 'src/profile_link.dart';
export 'src/runtime_error_banner.dart';
export 'src/agent_status_row.dart';
export 'src/agent_computer_offline_card.dart';
export 'src/now_card.dart';
export 'src/otter_indicator.dart';
export 'src/panel_notice.dart';
export 'src/public_page_mark.dart';
export 'src/chinese_community_page.dart';
export 'src/setup_resume_bar.dart';
export 'src/community_agreement_dialog.dart';
export 'src/invite_accept_page.dart';
export 'src/private_app_invite_page.dart';
export 'src/onboarding_previews.dart';

export 'src/primitive_tokens.dart';
export 'src/tokens/tokens.dart';

export 'src/attachment_gallery.dart';
export 'src/attachment_lightbox.dart';
export 'src/media_browser.dart';
export 'src/preview_route.dart';
export 'src/attachment_preview_shell.dart';
export 'src/attachment_transfer.dart';

export 'src/mobile_navigation.dart';
export 'src/workspace_button.dart';
export 'src/section_pager.dart';
export 'src/pull_to_refresh.dart';
export 'src/mermaid_toolbar_recipe.dart';

export 'src/sidebar_section.dart';
export 'src/sidebar_menus.dart';
export 'src/bottom_sheet.dart';
export 'src/sidebar_section_dialog.dart';
export 'src/settings_layout.dart';
export 'src/qr_code.dart';
export 'src/settings_resources.dart';
export 'src/settings_about_mobile.dart';
export 'src/feedback_inbox.dart';
export 'src/feedback_inbox_notice.dart';
export 'src/feedback_workspace.dart';
export 'src/settings_workspace.dart';
export 'src/raftbench/raftbench_panels.dart';
export 'src/raftbench/raftbench_models.dart';
export 'src/raftbench/raftbench_metrics.dart';
export 'src/raftbench/raftbench_rules.dart';
export 'src/raftbench/raftbench_manager_overview.dart';
export 'src/raftbench/raftbench_hosted_analysis.dart';
export 'src/raftbench/raftbench_legacy_rules.dart';
export 'src/raftbench/raftbench_findings.dart'
    show raftbenchEvidenceSource, raftbenchParseEvidenceTarget;
export 'src/raftbench/raftbench_page_view.dart';
export 'src/raftbench/raftbench_date_field.dart';
export 'src/meter.dart';
export 'src/app_card.dart';
export 'src/settings_applications.dart';
export 'src/app_detail_panel.dart';
export 'src/mcp_app_tools.dart';
export 'src/settings_app_editor.dart';
export 'src/settings_app_profile.dart';
export 'src/settings_app_setup.dart';
export 'src/public_server.dart';
export 'src/agent_dialogs.dart';
export 'src/invite_human_dialog.dart';
export 'src/role_permission_help_dialog.dart';
export 'src/agent_unavailable_panel.dart';
export 'src/settings_controls.dart';
export 'src/save_status.dart';
export 'src/settings_language.dart';
export 'src/settings_administration.dart';
export 'src/settings_administration_rows.dart';
export 'src/appearance_picker.dart';

export 'src/notification_center.dart';

export 'src/message_list_end_fade.dart';
export 'src/system_message.dart';

export 'src/composer_recipe.dart';
export 'src/composer_quote_chip.dart';
export 'src/tap_slop.dart' show RaftTapSlopHost, RaftTapTarget;
export 'src/composer_attachments.dart';
export 'src/composer_recoverable_uploads.dart';
export 'src/composer_drop_overlay.dart';
export 'src/external_agent_create_view.dart';
export 'src/external_agent_parts.dart';
export 'src/external_agent_setup.dart';
export 'src/report_issue_dialog.dart';
export 'src/sos_dialog.dart';

export 'src/avatar_content.dart';
export 'src/avatar_pixel_data.dart'
    show
        raftDefaultPixelAvatarKey,
        raftOttieAvatarKey,
        raftPixelAvatarColor,
        raftPixelAvatarData,
        raftPixelAvatarPalette;
export 'src/human_avatar_recipe.dart';
export 'src/human_pixel_avatar.dart'
    show
        RaftHumanPixelAvatar,
        RaftHumanPixelPainter,
        raftHumanAvatarHairColor,
        raftHumanAvatarImage,
        raftReleaseHumanAvatarImages;
export 'src/human_avatar_art.dart'
    show
        RaftHumanAvatarPixels,
        composeRaftHumanAvatar,
        raftHumanAvatarHairSwatch;
export 'src/avatar_image_cache.dart';
export 'src/sized_image.dart';

export 'src/message_row_recipe.dart';
export 'src/message_touch_taps.dart';
export 'src/timeline_time_reveal.dart';
export 'src/delegated_face.dart';
export 'src/message_saved_indicator.dart';
export 'src/message_read_status.dart';
export 'src/selected_text_quote.dart';
export 'src/message_translation.dart';
export 'src/message_semantics.dart';
export 'src/tooltip.dart';
export 'src/hover_card.dart';
export 'src/hover_dismiss_scope.dart';
export 'src/profile_preview_card.dart';
export 'src/runtime_usage_card.dart';
export 'src/runtime_version_line.dart';

export 'src/message_toolbar_glyphs.dart';
export 'src/mounted_reaction_recipe.dart';

export 'src/inline_thread_surface.dart';
export 'src/history_paywall.dart';

export 'src/mounted_avatar_recipe.dart';

export 'src/chat_composition.dart';

export 'src/quick_reaction_picker.dart';

export 'src/thread_composition.dart';
export 'src/thread_outline_metrics.dart';
export 'src/thread_followers.dart';
export 'src/quoted_message_card.dart';
export 'src/external_identity_panel.dart';
export 'src/avatar_button.dart';
export 'src/inline_media.dart';
export 'src/video_controls.dart';
export 'src/video_viewer.dart';

export 'src/attachment_tokens.dart';

export 'src/mounted_task_chip.dart';
export 'src/task_chip_list.dart';
export 'src/selection_bar.dart';
export 'src/task_handoff_card.dart';
export 'src/task_head_pull_down.dart';
export 'src/task_reason_popover.dart';
export 'src/task_v2_dialogs.dart';
export 'src/task_head_editor.dart';
export 'src/task_conversation_parts.dart';

export 'src/popover_surface.dart';
export 'src/recipes/popover.g.dart' show RaftPopoverRecipe;
export 'src/conversation_finder.dart';
export 'src/reduced_motion.dart';
export 'src/split_pane.dart';
export 'src/quick_switcher.dart';
export 'src/announcement_markdown.dart';
export 'src/artifact_collection_layout.dart';
export 'src/markdown_document.dart';
export 'src/announcement_modal.dart';
export 'src/quick_switcher_results.dart';

export 'src/conversation_surface.dart';

export 'src/timeline_composition.dart';
export 'src/panel_layout.dart';
export 'src/css_pixel_snap.dart';
export 'src/agent_create_form.dart' hide buildAgentDialog;
export 'src/env_vars_copy.dart';
export 'src/agent_combobox.dart';
export 'src/agent_profile.dart';
export 'src/agent_connection_insets.dart';
export 'src/dialog_card.dart';
export 'src/dismiss_scope.dart';
export 'src/link_scope.dart';
export 'src/copyable_code.dart';
export 'src/computer_surfaces.dart';
export 'src/mobile_computer_list.dart';
export 'src/computer_detail.dart';
export 'src/computer_revoked_notice.dart';
export 'src/computer_runtime_chips.dart';
export 'src/computer_runtime_install.dart';
export 'src/computer_owner_row.dart';
export 'src/others_agents_list.dart';
export 'src/computers_rack.dart';
export 'src/rack_restart_progress.dart';
export 'src/rack_row_popover.dart';
export 'src/rack_runtime_usage.dart';
export 'src/computer_manual_install.dart';
export 'src/upgrade_failure_hint_text.dart';
export 'src/computer_version_notice.dart';
export 'src/computer_release_notes.dart';
export 'src/computer_runtime_detection.dart';
export 'src/bulk_model_stepper.dart';
export 'src/add_computer_dialog.dart';
export 'src/channel_settings_sheet.dart';
export 'src/agent_chat_view.dart';
export 'src/channel_overflow_sheet.dart';
export 'src/create_channel_view.dart';
export 'src/create_task_view.dart';
export 'src/slack_bridge_wizard.dart';
export 'src/task_filter_control.dart';
export 'src/channel_members_view.dart';
export 'src/joint_server_badges.dart';

export 'src/channel_header.dart';
export 'src/agent_avatar_picker.dart';

export 'src/notification_settings_card.dart';
export 'src/notification_settings_rows.dart';
export 'src/cindy_setup_screen.dart';
export 'src/pro_offer.dart';
export 'src/referral_source_prompt.dart';
export 'src/setup_steps.dart';
export 'src/toast.dart';
export 'src/error_presentation.dart';

export 'src/workspace_mode_card.dart';

export 'src/editor_groups.dart';

export 'src/banner.dart';
export 'src/separator.dart';
export 'src/card.dart';
export 'src/combobox_panel.dart';

export 'src/css_opacity.dart';

export 'src/resource_cards.dart';
export 'src/timeline_bottom_button.dart';
export 'src/new_updates_button.dart';
export 'src/thread_resolution_body.dart';

export 'src/channel_resolution_body.dart';

export 'src/rail_attention.dart';

export 'src/workspace_shell.dart';
export 'src/server_switcher.dart';

export 'src/page_recipes.dart';
export 'src/sidebar_frame.dart';

export 'src/sidebar_indicators.dart';
export 'src/sidebar_thread_unread.dart';
export 'src/conversation_list_row.dart';
export 'src/mouse_double_click.dart';
export 'src/mobile_page_header.dart';
export 'src/product_empty_state.dart';
export 'src/task_timeline.dart';
export 'src/task_status_badge.dart';
export 'src/app_icon_choices.dart';
export 'src/markdown_editing.dart';
export 'src/composer_expand.dart';
export 'src/presentation.dart';
export 'src/form_presentation.dart';
export 'src/sheet.dart';
export 'src/composer_action_row.dart';
export 'src/composer_tool_button.dart';

export 'src/hover_region.dart';

/// The theme contract: the built-in packs and the id lookup the appearance
/// setting needs. Re-exported so a caller that already depends on raft_ui can
/// name a theme without adding a second dependency.
export 'package:raft_theme/raft_theme.dart'
    show
        builtInThemes,
        builtInTheme,
        packForThemeId,
        raftThemePackId,
        RaftThemePack,
        RaftThemeException;

export 'src/recipes/spinner.g.dart' show RaftSpinnerRecipeSize;

export 'src/window_chrome.dart';
export 'src/raft/list_row_action.dart';
export 'src/card_parts.dart' hide RaftCardScope;
export 'src/raft/fit_toolbar.dart';
export 'src/raft/inbox_item.dart';
export 'src/raft/swipe_row.dart';
export 'src/raft/inbox_row_done.dart';
export 'src/message_embed_frame.dart';
export 'src/app_link_card.dart';
export 'src/agent_context_view/agent_context_view.dart' hide RaftField;

export 'src/failed_turn_line.dart';
export 'src/ai_brand_icon.dart';
