import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";

const agentDir = new URL("../", import.meta.url);
const version = (await readFile(new URL("install/current-version", agentDir), "utf8")).trim();
const modules = new URL(`install/releases/${version}/node_modules/`, agentDir);
const dist = new URL("@earendil-works/pi-coding-agent/dist/", modules);
const { loadExtensions } = await import(new URL("core/extensions/loader.js", dist));
const { createAllToolRenderers } = await import(new URL("core/tools/renderers/index.js", dist));
const { initTheme, theme } = await import(new URL("modes/interactive/theme/theme.js", dist));
const { visibleWidth } = await import(new URL("@earendil-works/pi-tui/dist/index.js", modules));
initTheme("dark", false);

const extensionPath = new URL("extensions/minimal-tools.ts", agentDir).pathname;
const loaded = await loadExtensions([extensionPath], process.cwd());
assert.deepEqual(loaded.errors, []);
const resolver = loaded.extensions[0].toolRenderers[0];
const originals = createAllToolRenderers();
const renderer = (name) => resolver(name, () => originals[name]);
const options = { expanded: false, isPartial: false };
const result = (text, details = {}) => ({ content: [{ type: "text", text }], details });

function row(args = {}) {
  return {
    args,
    state: {},
    cwd: process.cwd(),
    expanded: false,
    isPartial: false,
    isError: false,
    showImages: false,
    executionStarted: true,
    argsComplete: true,
    outputPad: 1,
    keyText: () => "ctrl+o",
    keyHint: () => "ctrl+o to expand",
    invalidate() {},
  };
}

function renderCall(tool, context) {
  const component = tool.renderCall(context.args, theme, context);
  context.lastComponent = component;
  return component;
}

function renderResult(tool, value, context) {
  const component = tool.renderResult(value, {
    ...options,
    expanded: context.expanded,
    isPartial: context.isPartial,
  }, theme, context);
  context.lastComponent = component;
  return component;
}

for (const name of ["read", "grep", "find", "ls"]) {
  test(`${name}: repeated expansion preserves native result components and warnings`, () => {
    const tool = renderer(name);
    const context = row({ path: "example.txt", pattern: "hello" });
    const details = name === "grep" ? { matchLimitReached: 100 } : {};
    const value = result("hello", details);
    let native;
    for (let i = 0; i < 3; i++) {
      context.expanded = false;
      assert.deepEqual(renderResult(tool, value, context).render(100), []);
      context.expanded = true;
      const expanded = renderResult(tool, value, context);
      assert.equal(typeof expanded.setText, "function");
      assert.match(expanded.render(100).join("\n"), /hello/);
      if (name === "grep") assert.match(expanded.render(100).join("\n"), /100/);
      if (native) assert.equal(expanded, native);
      native = expanded;
    }
    context.expanded = false;
    context.isError = true;
    assert.match(renderResult(tool, result("permission denied"), context).render(100).join("\n"), /permission denied/);
  });
}

test("write: expansion reuses its native highlighter, not the compact Text", () => {
  const tool = renderer("write");
  const context = row({ path: "example.ts", content: "const answer = 42;" });
  let native;
  for (let i = 0; i < 3; i++) {
    context.expanded = false;
    const compact = renderCall(tool, context).render(100).join("\n");
    assert.match(compact, /example.ts/);
    assert.doesNotMatch(compact, /answer/);
    context.expanded = true;
    const expanded = renderCall(tool, context);
    assert.ok(expanded.highlighter);
    assert.match(expanded.render(100).join("\n"), /answer/);
    if (native) assert.equal(expanded, native);
    native = expanded;
  }
});

for (const name of ["bash", "powershell"]) {
  test(`${name}: compact previews fit width and normalize all newline forms`, () => {
    const tool = renderer(name);
    for (const command of [
      "node <<'JS'\nconst secret = 42;\nJS",
      "python3 - <<'PY'\r\nprint(42)\r\nPY",
      "echo first\recho second",
      `node -e '${"console.log(42);".repeat(60)}'`,
      `python3 -c '${"print(\"你好\");".repeat(60)}'`,
    ]) {
      const context = row({ command });
      const compact = renderCall(tool, context);
      for (const width of [1, 8, 24, 80, 140]) {
        const lines = compact.render(width);
        assert.equal(lines.length, 1);
        assert.ok(visibleWidth(lines[0]) <= width);
        assert.doesNotMatch(lines[0], /[\r\n]/);
      }
      assert.match(compact.render(80)[0], /ctrl\+o/);
      assert.doesNotMatch(compact.render(80)[0], /const secret/);
      context.expanded = true;
      const expanded = renderCall(tool, context).render(10000).join("\n");
      assert.ok(expanded.includes(command.split(/\r\n|\r|\n/)[0]));
    }
    const short = renderCall(tool, row({ command: "git status --short" })).render(80);
    assert.equal(short.length, 1);
    assert.match(short[0], /git status --short/);
    assert.doesNotMatch(short[0], /ctrl\+o/);
  });

  test(`${name}: collapsing before completion clears the native refresh timer`, () => {
    const tool = renderer(name);
    const context = row({ command: "sleep 1" });
    context.expanded = true;
    context.isPartial = true;
    try {
      renderCall(tool, context);
      const value = result("running");
      renderResult(tool, value, context);
      assert.ok(context.state.interval);
      context.expanded = false;
      assert.deepEqual(renderResult(tool, value, context).render(80), []);
      context.isPartial = false;
      assert.deepEqual(renderResult(tool, value, context).render(80), []);
      assert.equal(context.state.interval, undefined);
      context.expanded = true;
      assert.match(renderResult(tool, value, context).render(80).join("\n"), /running/);
    } finally {
      clearInterval(context.state.interval);
    }
  });
}

test("edit diffs and extension tools remain untouched", () => {
  assert.equal(renderer("edit"), originals.edit);
  const custom = {};
  assert.equal(resolver("interactive_shell", () => custom), custom);
  assert.equal(resolver("unknown", () => undefined), undefined);
});
