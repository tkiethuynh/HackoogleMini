#!/usr/bin/env node
/*
 * cdp_eval.mjs — evaluate JS on a Cast-device renderer via CDP (port 9222).
 *
 * Usage:
 *   node cdp_eval.mjs <file.js>            # evaluate file (wrapped, last expr value)
 *   node cdp_eval.mjs -e '<expr>'          # evaluate a one-liner expression
 *   node cdp_eval.mjs --host 192.168.9.96 --port 9222 -e '1+1'
 *
 * Picks the first page target from /json. Prints the JSON result object.
 * For raw snippets (no wrapper, statements allowed) use cdp_exec.mjs.
 */
import { readFileSync } from "node:fs";

function arg(name, def) {
  const i = process.argv.indexOf(name);
  return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : def;
}

const host = arg("--host", "192.168.9.96");
const port = arg("--port", "9222");
const exprFlag = process.argv.indexOf("-e");
let expr;
if (exprFlag >= 0) {
  expr = process.argv[exprFlag + 1];
} else {
  const file = process.argv[2];
  if (!file || file.startsWith("--")) {
    console.error("usage: cdp_eval.mjs <file.js> | -e '<expr>' [--host H] [--port P]");
    process.exit(2);
  }
  expr = readFileSync(file, "utf8");
}

const targets = await (await fetch(`http://${host}:${port}/json`)).json();
const page = targets.find((t) => t.type === "page") || targets[0];
if (!page || !page.webSocketDebuggerUrl) {
  console.error("no page target found:", JSON.stringify(targets));
  process.exit(1);
}

const ws = new WebSocket(page.webSocketDebuggerUrl);
let id = 0;
const pending = new Map();

function send(method, params = {}) {
  return new Promise((resolve, reject) => {
    const mid = ++id;
    pending.set(mid, { resolve, reject });
    ws.send(JSON.stringify({ id: mid, method, params }));
  });
}

ws.addEventListener("message", (ev) => {
  const msg = JSON.parse(typeof ev.data === "string" ? ev.data : ev.data.toString());
  if (msg.id && pending.has(msg.id)) {
    const { resolve, reject } = pending.get(msg.id);
    pending.delete(msg.id);
    if (msg.error) reject(new Error(JSON.stringify(msg.error)));
    else resolve(msg.result);
  }
});

await new Promise((res, rej) => {
  ws.addEventListener("open", res);
  ws.addEventListener("error", rej);
  setTimeout(() => rej(new Error("ws open timeout")), 8000);
});

try {
  const r = await send("Runtime.evaluate", {
    expression: `(async () => { ${expr.includes("\n") ? expr : "return (" + expr + ");"} })()`,
    returnByValue: true,
    awaitPromise: true,
    timeout: 120000,
  });
  if (r.exceptionDetails) {
    console.error("PAGE EXCEPTION:", JSON.stringify(r.exceptionDetails, null, 2));
    process.exit(3);
  }
  console.log(JSON.stringify(r.result, null, 2));
} catch (e) {
  console.error("CDP ERROR:", e.message);
  process.exit(1);
} finally {
  ws.close();
  process.exit(0);
}