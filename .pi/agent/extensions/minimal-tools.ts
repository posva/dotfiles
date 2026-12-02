import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { type Component, Container, Text, truncateToWidth, visibleWidth } from "@earendil-works/pi-tui";
import { homedir } from "node:os";

const compactTools = new Set([
  "read",
  "bash",
  "powershell",
  "grep",
  "find",
  "ls",
  "write",
]);

export default function (pi: ExtensionAPI) {
  const nativeCalls = new WeakMap<object, Component>();
  const nativeResults = new WeakMap<object, Component>();

  pi.registerToolRenderer((toolName, next) => {
    const original = next();
    if (!compactTools.has(toolName) || !original) return original;

    return {
      ...original,
      renderCall(args, theme, context) {
        const isShell = toolName === "bash" || toolName === "powershell";
        if (context.expanded || (!isShell && toolName !== "write")) {
          const component = original.renderCall?.(args, theme, {
            ...context,
            lastComponent: nativeCalls.get(context.state),
          }) ?? new Text(theme.fg("toolTitle", toolName), 0, 0);
          nativeCalls.set(context.state, component);
          return component;
        }

        if (isShell) {
          const command = typeof args.command === "string" ? args.command : "…";
          const lines = command.split(/\r\n|\r|\n/);
          const prompt = toolName === "powershell" ? "PS>" : "$";
          const heading = `${prompt} ${lines[0]}`;
          const expandKey = context.keyText("app.tools.expand") || "expand";
          return {
            render(width: number) {
              if (lines.length === 1 && visibleWidth(heading) <= width) {
                return [theme.fg("toolTitle", theme.bold(heading))];
              }

              const hidden = lines.length > 1 ? `+${lines.length - 1} lines; ` : "";
              const hint = ` … (${hidden}${expandKey})`;
              const available = Math.max(0, width - visibleWidth(hint));
              const preview = truncateToWidth(heading, available, "");
              return [truncateToWidth(
                theme.fg("toolTitle", theme.bold(preview)) + theme.fg("dim", hint),
                width,
              )];
            },
            invalidate() {},
          };
        }

        const path = typeof args.path === "string" ? args.path : "…";
        const home = homedir();
        const displayPath = path.startsWith(`${home}/`) ? `~${path.slice(home.length)}` : path;
        const lines = typeof args.content === "string" ? args.content.split("\n").length : undefined;
        const size = lines === undefined ? "" : theme.fg("dim", ` (${lines} lines)`);
        return new Text(
          theme.fg("toolTitle", theme.bold("write ")) + theme.fg("accent", displayPath) + size,
          0,
          0,
        );
      },
      renderResult(result, options, theme, context) {
        if (original.renderResult) {
          const component = original.renderResult(result, options, theme, {
            ...context,
            lastComponent: nativeResults.get(context.state),
          });
          nativeResults.set(context.state, component);
          return !options.expanded && !context.isError ? new Container() : component;
        }

        if (!options.expanded && !context.isError) return new Container();

        const output = result.content
          .filter((part) => part.type === "text")
          .map((part) => part.text)
          .join("\n");
        return new Text(theme.fg(context.isError ? "error" : "toolOutput", output), 0, 0);
      },
    };
  });
}
