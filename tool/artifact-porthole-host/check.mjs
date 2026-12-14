#!/usr/bin/env node
// Checks the Artifact frame host bundle in a real browser: Porthole's core and shell (from a Raft
// Web checkout that has its dependencies installed, as build.mjs uses) in headless Chromium, a
// local Porthole content server on *.content.localhost, and the wrapper page as the app builds it
// (artifact_frame_bridge.dart `artifactWrapperHtml`: its CSP, its nonce; Dart's calls run as
// runJavaScript does, past the CSP). It mounts a page with a bare link to another Artifact and
// checks the wrapper's link labels: given before the mount, kept for a new run (Porthole forgets
// them on each), cleared with an empty list; and the compiled sandbox and the nonce on `ready`.
// Usage: node check.mjs <raft-source checkout> <bundle.js>
import { createRequire } from "node:module";
import { readFile } from "node:fs/promises";
import { createServer } from "node:net";
import { join, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const [source, bundlePath] = process.argv.slice(2);
if (!source || !bundlePath) {
  console.error("Usage: node check.mjs <raft-source checkout> <bundle.js>");
  process.exit(2);
}
const require = createRequire(join(resolve(source), "packages/web/package.json"));
const load = (name) => import(pathToFileURL(require.resolve(name)).href);
const { defineDisplays, LIBRARY_CDNS } = await load("@botiverse/porthole");
const { createContentHost, memoryTicketStore, prefixedName } = await load("@botiverse/porthole/server");
const { nodeServer } = await load("@botiverse/porthole/node");
const { chromium } = require("playwright");

const port = await new Promise((done) => {
  const probe = createServer().listen(0, () => {
    const { port } = probe.address();
    probe.close(() => done(port));
  });
});
const appOrigin = `http://localhost:${port}`;
const domain = `content.localhost:${port}`;
const TARGET = "https://app.raft.build/artifacts/AAAAAAAAAAAAAAAAAAAAAA";
const PAGE = `<!doctype html><html><body><p><a id="bare" href="${TARGET}">${TARGET}</a></p><p><a id="worded" href="${TARGET}">Our roadmap</a></p><h2>Pricing</h2><p id="plain">Plain words to select</p>`
  + `<div style="height:1400px">filler</div><p id="far">A passage far below</p></body></html>`;
// The content Worker's served config (raftContentDisplays.ts), without its storage scope.
const displays = defineDisplays({
  artifact: {
    preset: "artifact",
    options: {
      egress: LIBRARY_CDNS,
      runtime: "1",
      capabilities: { annotate: {}, comments: {}, copyText: {}, find: {}, linkLabels: {}, openLink: {} },
      layout: { kind: "fill" },
      errors: "host",
    },
  },
});
const instance = { scope: "page", document: { kind: "artifact", id: "page", version: "1" } };
const content = createContentHost({
  domain,
  appOrigins: [appOrigin],
  secret: "a".repeat(43),
  tickets: memoryTicketStore(),
  displays,
  name: prefixedName("a-"),
  instance: (proposal) => (proposal.document.id === "page" ? instance : null),
  access: () => ({ viewer: "ada", subject: "ada" }),
  source: async () => ({ html: PAGE }),
  log: () => {},
});
const wrapper = `<!doctype html><html data-bridge-nonce="N0NCE"><head><meta charset="utf-8">`
  + `<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'none'; style-src 'unsafe-inline'; frame-src http://*.${domain}; base-uri 'none'; form-action 'none'">`
  + `<style>html,body{margin:0;height:100%}#frame{position:fixed;inset:0}#frame iframe{border:0}</style>`
  + `</head><body><div id="frame"></div></body></html>`;
const app = async (request) => {
  if (new URL(request.url).pathname === "/") return new Response(wrapper, { headers: { "content-type": "text/html" } });
  return new Response("not found", { status: 404 });
};
const server = nodeServer({ content, app });
await new Promise((resolve) => server.listen(port, resolve));
content.start();

const results = [];
const check = (name, ok, detail) => { results.push({ name, ok, detail }); console.log(`${ok ? "PASS" : "FAIL"} ${name}${detail === undefined ? "" : `: ${JSON.stringify(detail)}`}`); };
let browser = null;
try {
  browser = await chromium.launch();
  const page = await browser.newPage();
  // The wrapper's CSP allows no fetch: Dart answers `locate` from outside the page, as here.
  await page.exposeFunction("__issue", () => content.server.issue(instance, { viewer: "ada" }));
  await page.goto(`${appOrigin}/`);
  // Dart's side of the channel: record every message; answer `locate` with a new location.
  await page.evaluate(() => {
    window.__out = [];
    window.RaftArtifactBridge = {
      postMessage(raw) {
        const message = JSON.parse(raw);
        window.__out.push(message);
        if (message.type === "locate") {
          window.__issue().then((location) => RaftArtifactHost.answer(message.detail.id, true, location));
        }
      },
    };
  });
  await page.evaluate(await readFile(bundlePath, "utf8"));
  const messages = (type) => page.evaluate((t) => window.__out.filter((m) => m.type === t), type);
  check("ready carries the nonce", (await messages("ready"))[0]?.nonce === "N0NCE");
  // Labels given before the display is mounted are kept for it.
  await page.evaluate((href) => RaftArtifactHost.linkLabels([{ href, text: "Roadmap", tag: "artifact-markdown" }]), TARGET);
  const location = await content.server.issue(instance, { viewer: "ada" });
  await page.evaluate(({ location, domain }) => RaftArtifactHost.mount({ location, id: "pt_x", version: 1, title: "probe", contentDomain: domain, scheme: "light", theme: {} }), { location, domain });
  const compiled = (await messages("compiled"))[0]?.detail;
  check("compiled sandbox equals ARTIFACT_FRAME_SANDBOX", compiled?.sandboxMatchesWeb === true, compiled);
  const initialized = async (n) => page.waitForFunction((n) => window.__out.filter((m) => m.type === "initialized").length >= n, n, { timeout: 20000 });
  const contentFrame = () => page.frames().find((f) => f.url().includes(`.${domain}`) && !f.url().includes("/door"));
  const linkState = async () => {
    const frame = contentFrame();
    return frame.evaluate(() => ({
      bare: document.getElementById("bare")?.textContent,
      bareTag: document.getElementById("bare")?.getAttribute("data-porthole-label"),
      worded: document.getElementById("worded")?.textContent,
      wordedTag: document.getElementById("worded")?.getAttribute("data-porthole-label"),
    }));
  };
  const until = async (want) => {
    for (let i = 0; i < 50; i++) {
      try {
        const state = await linkState();
        if (want(state)) return state;
      } catch {}
      await page.waitForTimeout(100);
    }
    return linkState().catch((e) => String(e));
  };
  await initialized(1);
  let state = await until((s) => s.bare === "Roadmap");
  check("first run: the bare link shows its label", state.bare === "Roadmap" && state.bareTag === "artifact-markdown", state);
  check("first run: a worded link keeps its words, tagged", state.worded === "Our roadmap" && state.wordedTag === "artifact-markdown", state);
  // A new run (Porthole forgets the labels) is labelled again.
  await page.evaluate(() => RaftArtifactHost.reload());
  await initialized(2);
  state = await until((s) => s.bare === "Roadmap");
  check("after reload: the bare link is labelled again", state.bare === "Roadmap", state);
  // No labels: the links get their own words back.
  await page.evaluate(() => RaftArtifactHost.linkLabels([]));
  state = await until((s) => s.bare === TARGET);
  check("labels cleared: the bare link shows its address", state.bare === TARGET && !state.bareTag, state);
  // Selection comments (#403): Dart starts text selection, the page's settled selection comes back
  // as Porthole's `selected` report, and `clearSelection` takes it away with no `unselected`.
  await page.evaluate(() => RaftArtifactHost.annotations("start", { elements: false, text: true }));
  const acks = async () => (await messages("annotationsAck")).map((m) => m.detail);
  check("start is acknowledged without an error", (await acks()).some((a) => a.action === "start" && !a.error), await acks());
  const plain = await contentFrame().$("#plain");
  const box = await plain.boundingBox();
  await page.mouse.move(box.x + 1, box.y + box.height / 2);
  await page.mouse.down();
  await page.mouse.move(box.x + box.width - 1, box.y + box.height / 2, { steps: 8 });
  await page.mouse.up();
  const selected = async () => (await messages("annotation")).map((m) => m.detail).filter((r) => r?.type === "selected");
  for (let i = 0; i < 50 && (await selected()).length === 0; i++) await page.waitForTimeout(100);
  const report = (await selected())[0];
  const quote = report?.anchor?.selectors?.find((s) => s.type === "TextQuoteSelector");
  check("a settled text selection is reported with its quote", report?.anchor?.kind === "text" && quote?.exact === "Plain words to select" && report.anchor.context?.headings?.at(-1) === "Pricing", report);
  const pageSelection = () => contentFrame().evaluate(() => String(getSelection()));
  await page.evaluate(() => RaftArtifactHost.annotations("clearSelection"));
  for (let i = 0; i < 30 && (await pageSelection()) !== ""; i++) await page.waitForTimeout(100);
  check("clearSelection is acknowledged without an error", (await acks()).some((a) => a.action === "clearSelection" && !a.error), await acks());
  check("clearSelection takes the page's selection away", (await pageSelection()) === "", await pageSelection());
  await page.evaluate(() => RaftArtifactHost.annotations("stop"));

  // The comments' marks (#406). Dart sends what artifact_comment_marks.dart builds; Porthole
  // draws every mark itself (a posted thread's passage highlighted with its numbered bubble, a
  // draft's dashed and hollow) and says where each one landed.
  const quoteMark = (id, exact, extra) => ({ id, anchor: { kind: "text", label: exact, selectors: [{ type: "TextQuoteSelector", exact }] }, ...extra });
  await page.evaluate((marks) => RaftArtifactHost.annotations("show", marks), [
    quoteMark("c-here", "Plain words to select", { count: 2 }),
    quoteMark("c-far", "A passage far below", { count: 150 }),
    quoteMark("c-gone", "Words this page does not have", { count: 1 }),
    quoteMark("d-draft", "Our roadmap", { kind: "draft" }),
  ]);
  const anchored = async () => (await messages("annotation")).map((m) => m.detail).filter((r) => r?.type === "anchored");
  for (let i = 0; i < 50 && (await anchored()).length === 0; i++) await page.waitForTimeout(100);
  const placed = (await anchored()).at(-1);
  const stateOf = (id) => placed?.results?.find((r) => r.id === id);
  check("show is acknowledged without an error", (await acks()).some((a) => a.action === "show" && !a.error), await acks());
  check("every mark's place is reported, with the document box Dart would need for a margin",
    stateOf("c-here")?.state === "attached" && typeof stateOf("c-here")?.documentRect?.y === "number" && typeof placed?.scroll?.y === "number", placed);
  check("a passage the page no longer has is orphaned", stateOf("c-gone")?.state === "orphaned", stateOf("c-gone"));
  check("a draft's mark is placed like a posted one", stateOf("d-draft")?.state === "attached", stateOf("d-draft"));
  // The bubble sits just after the passage's box: click it as a reader does.
  const here = stateOf("c-here").rect;
  await page.mouse.click(here.x + here.width + 14, here.y + here.height / 2);
  const activated = async () => (await messages("annotation")).map((m) => m.detail).filter((r) => r?.type === "activated");
  for (let i = 0; i < 30 && (await activated()).length === 0; i++) await page.waitForTimeout(100);
  check("a mark clicked in the page is reported with its id", (await activated())[0]?.id === "c-here", (await activated())[0]);
  // `focus` scrolls to a mark the page was given, and is refused for any other id: Dart must
  // never ask for one it did not show (artifact_frame_view.dart `_mark`).
  const scrollY = () => contentFrame().evaluate(() => document.scrollingElement.scrollTop);
  const anchoredCount = (await anchored()).length;
  await page.evaluate(() => RaftArtifactHost.annotations("focus", "c-far"));
  for (let i = 0; i < 30 && (await scrollY()) === 0; i++) await page.waitForTimeout(100);
  check("focus scrolls the page to that mark", (await scrollY()) > 0, await scrollY());
  const answer = (await anchored()).slice(anchoredCount)[0];
  check("the report that answers a focus names only that mark, so a partial report must not say a passage is back",
    answer?.results?.length === 1 && answer.results[0].id === "c-far", answer);
  await page.evaluate(() => RaftArtifactHost.annotations("focus", "never-shown"));
  for (let i = 0; i < 30 && !(await acks()).some((a) => a.action === "focus" && a.error); i++) await page.waitForTimeout(100);
  check("focus of a mark the page was not shown is refused", (await acks()).some((a) => a.action === "focus" && a.error), await acks());

  const errors = await messages("hostError");
  check("no host errors", errors.length === 0, errors);
} finally {
  await browser?.close();
  server.close();
  content.close();
}
process.exit(results.every((r) => r.ok) ? 0 : 1);
