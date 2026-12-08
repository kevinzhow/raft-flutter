import 'close_surface.dart';

const _artifactDialogClose = {
  Affordance.x,
  Affordance.esc,
  Affordance.systemBack,
};

const artifactHomeSurfaces = <CloseSurface>[
  CloseSurface(
    'artifact-collection-viewer',
    kind: SurfaceKind.viewer,
    web: 'ArtifactsDashboard.tsx mounts an in-column Viewer. Back on phone, close on wide layouts, and Escape.',
    phone: {Affordance.back, Affordance.esc, Affordance.systemBack},
    fold: {Affordance.x, Affordance.esc, Affordance.systemBack},
    desktop: {Affordance.x, Affordance.esc, Affordance.systemBack},
    files: ['lib/features/artifacts/artifact_dashboard.dart'],
  ),
  CloseSurface(
    'artifact-dashboard-page',
    kind: SurfaceKind.panel,
    web: 'ArtifactsDashboard.tsx: leave with workspace navigation or browser Back.',
    phone: {Affordance.back},
    none: {
      'fold':
          'The dashboard replaces the workspace section, without an overlay.',
      'desktop': 'Select another workspace rail destination to leave.',
    },
    files: ['lib/features/artifacts/artifact_dashboard.dart'],
  ),
  CloseSurface(
    'artifact-public-page',
    kind: SurfaceKind.viewer,
    web: 'PublicArtifactPage.tsx: standalone route, browser Back.',
    phone: {Affordance.back},
    fold: {Affordance.back},
    desktop: {Affordance.back},
    files: ['lib/features/artifacts/artifact_public_page.dart'],
  ),
  CloseSurface(
    'public-artifact-menu',
    kind: SurfaceKind.popup,
    web: 'PublicArtifactAiActions.tsx: Escape and an outside press dismiss.',
    webOutside: WebOutside.closes,
    phone: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    fold: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    desktop: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    files: ['lib/features/artifacts/artifact_public_page.dart'],
  ),
  CloseSurface(
    'artifact-dashboard-filter',
    kind: SurfaceKind.popup,
    web: 'ArtifactFilterCombobox.tsx: Escape and an outside press dismiss.',
    webOutside: WebOutside.closes,
    phone: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    fold: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    desktop: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    files: ['lib/features/artifacts/artifact_dashboard_filter.dart'],
  ),
  CloseSurface(
    'artifact-manage-dialog',
    kind: SurfaceKind.dialog,
    web: 'ArtifactRenameDialog.tsx and ArtifactNarrowHome.tsx: Escape and Cancel close while idle.',
    webOutside: WebOutside.stays,
    phone: {Affordance.back, Affordance.esc, Affordance.systemBack},
    fold: {Affordance.back, Affordance.esc, Affordance.systemBack},
    desktop: {Affordance.back, Affordance.esc, Affordance.systemBack},
    files: ['lib/features/artifacts/artifact_manage_dialogs.dart'],
  ),
  CloseSurface(
    'artifact-forward-dialog',
    kind: SurfaceKind.dialog,
    web: 'ArtifactForwardDialog.tsx: Escape and Cancel close while idle.',
    webOutside: WebOutside.stays,
    phone: _artifactDialogClose,
    fold: _artifactDialogClose,
    desktop: _artifactDialogClose,
    files: ['lib/features/artifacts/artifact_forward_dialog.dart'],
  ),
];

/// The workspace Artifact viewer (WP-ART1).
const artifactSurfaces = <CloseSurface>[
  CloseSurface(
    'workspace-artifact-viewer',
    kind: SurfaceKind.viewer,
    web: 'openArtifactInPlace.ts:26-33: outside the app shell an Artifact link is followed to its own page (browser Back); ArtifactViewer.tsx Back on a phone, Esc (useArtifactSurfaceKeyDown). Inside the shell it opens in place (shell-artifact-column, the channel column, the list slot)',
    phone: {Affordance.back, Affordance.esc, Affordance.systemBack},
    fold: {Affordance.back, Affordance.esc, Affordance.systemBack},
    desktop: {Affordance.back, Affordance.esc, Affordance.systemBack},
    files: ['lib/features/artifacts/artifact_place.dart'],
    status: 'fixed',
    fix: 'a page at every width (the full-bleed window over a wide workspace is gone, #380)',
  ),
  CloseSurface(
    'artifact-delete-confirm',
    kind: SurfaceKind.dialog,
    web: 'ArtifactViewerMenu.tsx mounts ConfirmDialog. X, Escape and Cancel close while idle. The scrim stays open.',
    webOutside: WebOutside.stays,
    phone: _artifactDialogClose,
    fold: _artifactDialogClose,
    desktop: _artifactDialogClose,
    files: ['lib/features/artifacts/artifact_viewer_page.dart'],
  ),
  CloseSurface(
    'artifact-display-report',
    kind: SurfaceKind.panel,
    web: 'ArtifactSurface.tsx opens the comment list beside the Viewer or in a Drawer on phones.',
    phone: {
      Affordance.x,
      Affordance.esc,
      Affordance.scrim,
      Affordance.systemBack,
      Affordance.drag,
    },
    fold: _artifactDialogClose,
    desktop: _artifactDialogClose,
    files: ['lib/features/artifacts/artifact_viewer_page.dart'],
  ),
  CloseSurface(
    'artifact-details',
    kind: SurfaceKind.dialog,
    web: 'ArtifactDetailsTitle.tsx:94-95,124-133: the head title (PanelTitleTrigger) opens a 320px Popover with no backdrop and no X. Escape and an outside press close it, and useCloseOnExternalLeave adds a press or Escape in the Artifact page.',
    webOutside: WebOutside.closes,
    phone: {
      Affordance.x,
      Affordance.esc,
      Affordance.scrim,
      Affordance.systemBack,
      Affordance.drag,
    },
    fold: {
      Affordance.x,
      Affordance.esc,
      Affordance.scrim,
      Affordance.systemBack,
    },
    desktop: {
      Affordance.x,
      Affordance.esc,
      Affordance.scrim,
      Affordance.systemBack,
    },
    files: ['lib/features/artifacts/artifact_details.dart'],
    status: 'approved',
    fix: "Placement approved by Kevin in place of Web's title popover: a bottom sheet below 768 and a 420px dialog card from 768, opened from the head's info button or from ⋯ where the head folds it. A modal surface adds the X, system back and (sheet) a drag down. The scrim press is Web's outside press.",
  ),
  CloseSurface(
    'artifact-share',
    kind: SurfaceKind.dialog,
    web: "ArtifactShareMenu.tsx:443-471,479-551: the head's Share button (or ⋯ → Share on a narrow phone head) opens a 320px non-modal Popover on desktop, closed by Escape, an outside press and useCloseOnExternalLeave; on a phone a bottom Drawer, closed by its scrim, a drag down and Escape.",
    webOutside: WebOutside.closes,
    phone: {
      Affordance.x,
      Affordance.esc,
      Affordance.scrim,
      Affordance.systemBack,
      Affordance.drag,
    },
    fold: {
      Affordance.x,
      Affordance.esc,
      Affordance.scrim,
      Affordance.systemBack,
    },
    desktop: {
      Affordance.x,
      Affordance.esc,
      Affordance.scrim,
      Affordance.systemBack,
    },
    files: ['lib/features/artifacts/artifact_share_panel.dart'],
    fix: "Placed as artifact-details is: a bottom sheet below 768 and a 320px dialog card from 768, opened from ⋯ → Share. The modal surface adds the X and system back; the scrim press is Web's outside press, the drag down the Drawer's.",
  ),
];

const artifactDiscussionSurfaces = <CloseSurface>[
  CloseSurface(
    'artifact-comments',
    kind: SurfaceKind.panel,
    web: 'ArtifactCommentsPanel.tsx: close button and Escape; bottom sheet on phones (ArtifactSurface.tsx)',
    phone: {Affordance.x, Affordance.esc, Affordance.systemBack},
    fold: {Affordance.x, Affordance.esc, Affordance.systemBack},
    desktop: {Affordance.x, Affordance.esc, Affordance.systemBack},
    files: ['lib/features/artifacts/artifact_comments_panel.dart'],
  ),
  CloseSurface(
    'artifact-comment-actions',
    kind: SurfaceKind.popup,
    web: 'ArtifactCommentsPanel.tsx: comment More opens Edit and Delete. Escape and outside press dismiss.',
    phone: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    fold: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    desktop: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    files: ['lib/features/artifacts/artifact_comments_panel.dart'],
  ),
  CloseSurface(
    'artifact-comment-delete',
    kind: SurfaceKind.dialog,
    web: 'ArtifactCommentsPanel.tsx: ConfirmDialog cancel, Escape, and outside press stays.',
    webOutside: WebOutside.stays,
    phone: {Affordance.back, Affordance.esc, Affordance.systemBack},
    fold: {Affordance.back, Affordance.esc, Affordance.systemBack},
    desktop: {Affordance.back, Affordance.esc, Affordance.systemBack},
    files: ['lib/features/artifacts/artifact_comments_panel.dart'],
  ),
  CloseSurface(
    'artifact-review-discard',
    kind: SurfaceKind.popup,
    web: 'ArtifactReviewParts.tsx anchors the batch confirmation to Discard all. Cancel, Escape, and an outside press close it.',
    webOutside: WebOutside.closes,
    none: {
      'phone': "The phone page has no drafts bar (Web ArtifactSurface.tsx:644 `hidden={talkBar}`) and its drafts list has no Discard all (ArtifactCommentsPanel.tsx:580-601): the status line sends the drafts.",
    },
    fold: {
      Affordance.back,
      Affordance.esc,
      Affordance.scrim,
      Affordance.systemBack,
    },
    desktop: {
      Affordance.back,
      Affordance.esc,
      Affordance.scrim,
      Affordance.systemBack,
    },
    files: ['lib/features/artifacts/artifact_review_batch_bar.dart'],
  ),
];

/// Where an Artifact opens in place: the app shell's column (Web
/// ShellArtifactHost) and over a dialog's card (Web ArtifactCoverViewer).
const artifactPlaceSurfaces = <CloseSurface>[
  CloseSurface(
    'shell-artifact-column',
    kind: SurfaceKind.panel,
    web: 'ShellArtifactHost.tsx:9-24 with ArtifactViewer.tsx: X (artifact-viewer-close) and Esc (useArtifactSurfaceKeyDown); the address change closes it (useArtifactShell)',
    none: {
      'phone': 'A phone opens the Artifact as a page (workspace-artifact-viewer), as Web covers the main area with Back.',
    },
    fold: {Affordance.x, Affordance.esc, Affordance.systemBack},
    desktop: {Affordance.x, Affordance.esc, Affordance.systemBack},
    files: ['lib/features/artifacts/shell_artifact_column.dart'],
  ),
  CloseSurface(
    'artifact-dialog-cover',
    kind: SurfaceKind.viewer,
    web: 'ShellArtifactHost.tsx ArtifactCoverViewer over the dialog card (artifactViewerStore.ts:22-23,233-238): X (artifact-viewer-close) and Esc (useArtifactSurfaceKeyDown); the dialog closing closes it',
    none: {
      'phone': 'A phone shows the task as a page and opens the Artifact as a page over it (workspace-artifact-viewer).',
    },
    fold: {Affordance.x, Affordance.esc, Affordance.systemBack},
    desktop: {Affordance.x, Affordance.esc, Affordance.systemBack},
    files: ['lib/features/artifacts/artifact_dialog_cover.dart'],
  ),
];
