"""Web v1.63 route cases with paths supplied outside the immediate call."""
import importlib.util
import sys
import tempfile
import unittest
from pathlib import Path

SPEC = importlib.util.spec_from_file_location(
    "capability_parity", Path(__file__).resolve().parents[1] / "capability_parity.py"
)
cp = importlib.util.module_from_spec(SPEC)
sys.modules["capability_parity"] = cp
SPEC.loader.exec_module(cp)


class V163RouteTests(unittest.TestCase):
    def test_dynamic_web_routes(self):
        cases = {
            "features/agent/externalAgentCard.ts": (
                """
export async function cancelExternalAgentLogin(target: { messageId: string } | { agentId: string }) {
  const path = "messageId" in target
    ? `/actions/${encodeURIComponent(target.messageId)}/external-agent-login/cancel`
    : `/agents/${encodeURIComponent(target.agentId)}/external-agent-login/cancel`;
  await api.post(path);
}
""",
                [
                    ("POST", "/actions/:id/external-agent-login/cancel"),
                    ("POST", "/agents/:id/external-agent-login/cancel"),
                ],
            ),
            "features/apps/InstalledAppAgentAccess.tsx": (
                """
const switchPath = useCallback(
  (agentId: string) => (routeSwitchPath ? routeSwitchPath(agentId) : `/integrations/agents/${agentId}/apps/${appId}`),
  [appId, routeSwitchPath],
);
const vouchPath = routes?.vouchPath ?? `/integrations/clients/${appId}/server-vouch`;
await api.put(switchPath(row.agentId), { enabled });
await api.put(vouchPath, { vouched: false });
await withSecondFactorStepUp(() => api.put(vouchPath, { vouched: true }), "agentAccess");
""",
                [
                    ("PUT", "/integrations/agents/:id/apps/:id"),
                    ("PUT", "/mcp/agents/:id/assignments/:id"),
                    ("PUT", "/integrations/clients/:id/server-vouch"),
                    ("PUT", "/mcp/apps/:id/server-vouch"),
                    ("PUT", "/integrations/clients/:id/server-vouch"),
                    ("PUT", "/mcp/apps/:id/server-vouch"),
                ],
            ),
            "pages/AppStepUpPage.tsx": (
                """
function requestPath(requestId: string, rest = ""): string {
  return `/auth/app-login/step-up/requests/${encodeURIComponent(requestId)}${rest}`;
}

await api.get(requestPath(requestId));
await api.post(requestPath(requestId, "/options"), {});
await api.post(requestPath(requestId, "/verify"), { webauthn });
await api.post(requestPath(requestId, "/cancel"), {});
""",
                [
                    ("GET", "/auth/app-login/step-up/requests/:id"),
                    ("POST", "/auth/app-login/step-up/requests/:id/options"),
                    ("POST", "/auth/app-login/step-up/requests/:id/verify"),
                    ("POST", "/auth/app-login/step-up/requests/:id/cancel"),
                ],
            ),
            "store/inboxActivityWrites.ts": (
                """
await api.post(objectActivityRoute(action), body, { headers });
""",
                [
                    ("POST", "/objects/activity/done"),
                    ("POST", "/objects/activity/undone"),
                    ("POST", "/objects/activity/read"),
                ],
            ),
            "store/machineStore.ts": (
                """
const { data } = await api.get(
            // Every scan here is a person's Refresh: not the Computer's cached answer.
            `/servers/${serverId}/machines/${machineId}/workspaces?refresh=1`,
);
""",
                [("GET", "/servers/:id/machines/:id/workspaces")],
            ),
            "components/task/tasksPage/tasksPageApi.ts": (
                'const { data } = await api.get(`/tasks/server/counts${query ? `?${query}` : ""}`);',
                [("GET", "/tasks/server/counts")],
            ),
            "components/settings/mcpApps/accountModel/mcpAccountModelApi.ts": (
                'const { data } = await api.put<McpSharedAccountChange>(`/mcp/accounts/${accountId}/default${options.dryRun ? "?dryRun=1" : ""}`, {});',
                [("PUT", "/mcp/accounts/:id/default")],
            ),
            "utils/runtimeAuthClient.ts": (
                """
class RuntimeAuthClient {
  async installRuntime(serverId: string, machineId: string, runtime: string) {
    const url = `/servers/${serverId}/machines/${machineId}/runtimes/${runtime}/install`;
    await this.postWaitingOnComputer(serverId, url, {}, budgetMs);
  }
}
export const runtimeAuthApiHttp: RuntimeAuthHttp = {
  get: async <T,>(url: string, serverId: string) => (await api.get<T>(url, { headers: { "X-Server-Id": serverId } })).data,
  post: async <T,>(url: string, body: unknown, serverId: string) =>
    (await api.post<T>(url, body ?? {}, { headers: { "X-Server-Id": serverId } })).data,
};
""",
                [("POST", "/servers/:id/machines/:id/runtimes/:id/install")],
            ),
        }
        for rel, (source, expected) in cases.items():
            with self.subTest(file=rel), tempfile.TemporaryDirectory() as directory:
                path = Path(directory, "packages", "web", "src", rel)
                path.parent.mkdir(parents=True)
                path.write_text(source, encoding="utf-8")
                calls = cp.extract_web(directory)
                self.assertEqual([(call.method, call.key_path) for call in calls], expected)
                self.assertTrue(all(call.resolved for call in calls))



if __name__ == "__main__":
    unittest.main()
