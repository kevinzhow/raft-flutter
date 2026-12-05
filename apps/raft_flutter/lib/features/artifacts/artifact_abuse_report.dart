import 'artifact_models.dart';

// Web `apps/artifacts/artifactAbuseReport.ts`.

/// Where "Report abuse" writes to: the contact address the site already uses.
const artifactAbuseEmail = 'contact@raft.build';

/// What "Report abuse" opens: a mail to the contact address, its subject
/// Raft's own words and its body the Artifact's link, so whoever reads it
/// knows which one. One copy for the two places it is offered: the public
/// page's menu and, for a reader from another server, the viewer's.
Uri artifactAbuseMail(Uri address, String subject) => Uri(
  scheme: 'mailto',
  path: artifactAbuseEmail,
  query:
      'subject=${Uri.encodeComponent(subject)}'
      '&body=${Uri.encodeComponent(address.toString())}',
);

/// Web `readsAsOutsider`: a reader of another server's public Artifact. They
/// have none of its server's people to tell, so Report abuse is theirs. A
/// member of the Artifact's own server is not offered it.
bool artifactReadsAsOutsider(ArtifactCard card) =>
    card.home.kind == 'public' && card.fromAnotherServer;
