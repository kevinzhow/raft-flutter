import ParityExtAnchorsViewer from "../src/apps/artifacts/ArtifactViewer";
import type { ArtifactId as ParityExtAnchorsId } from "@botiverse/raft-shared";
import parityExtAnchorsFixture from "virtual:parity-ext/artifact-anchors";
import { setServerFeatureFlagForTests as setParityExtArtifactAnchorsFlag } from "../src/store/serverFeatureFlags";

function ParityExtAnchors({ caseId, phone }: { caseId: string; phone: boolean }) {
  useMemo(() => {
    primeDirectVisualStores(caseId);
    setParityExtArtifactAnchorsFlag(fxServer.id, "workspace_artifacts_v0", true);
    // Page order: grouped by what each thread is on, as the Flutter list is.
    window.localStorage.setItem("raft:artifacts:comments:sort:v1", "page");
  }, [caseId]);
  const id = parityExtAnchorsFixture.artifactId as ParityExtAnchorsId;
  const target = useMemo(() => ({ id, version: null }), [id]);
  return (
    <main className="thread-layout-container flex h-screen w-screen flex-col bg-layer-canvas" data-visual-case={caseId}>
      <ParityExtAnchorsViewer
        target={target}
        source="message_card"
        expanded={!phone}
        covering={phone}
        ownBack={phone}
        onClose={() => {}}
      />
    </main>
  );
}

function parityExtArtifactAnchorsElement() {
  const params = new URLSearchParams(window.location.search);
  const id = params.get("case") ?? "";
  return id.startsWith("components.artifact-anchors.")
    ? <ParityExtAnchors caseId={id} phone={params.get("platform") === "mobile"} />
    : null;
}
