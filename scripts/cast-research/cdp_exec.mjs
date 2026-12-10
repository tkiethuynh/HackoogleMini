#!/usr/bin/env node
/*
 * cdp_exec.mjs — evaluate JS on a Cast-device renderer via CDP.
 *
 * Unlike cdp_eval.mjs this uses Runtime.evaluate with the raw expression
 * (no async wrapper), so top-level `return`-free snippets behave like a
 * console paste. Designed for long-running probes with generous timeouts.
 *
 * Usage:
 *   node cdp_exec.mjs <file.js> [--host H] [--port P] [--timeout ms]
 */
import { readFileSync } from "node:fs";

function arg(name, def) {
  const i = process.argv.indexOf(name);
  return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : def;
}

const host = arg("--host", "192.168.9.96");
const port = arg("--port", "9222");
const timeoutMs = parseInt(arg("--timeout", "180000"), 10);
const file = process.argv[2];
if (!file || file.startsWith("--")) {
  console.error("usage: cdp_exec.mjs <file.js> [--host H] [--port P] [--timeout ms]");
  process.exit(2);
}
const expr = readFileSync(file, "utf8");

const targets = await (await fetch(`http://${host}:${port}/json`)).json();
const page = targets.find((t) => t.type === "page") || targets[0];
if (!page || !page.webSocketDebuggerUrl) {
  console.error("no page target found:", JSON.stringify(targets));
  process.exit(1);
}

const ws = new WebSocket(page.webSocketDebuggerUrl);
let id = 0;
const pending = new Map();
const events = [];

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
  } else if (msg.method) {
    events.push(msg);
  }
});

await new Promise((res, rej) => {
  ws.addEventListener("open", res);
  ws.addEventListener("error", rej);
  setTimeout(() => rej(new Error("ws open timeout")), 8000);
});

try {
  const t0 = Date.now();
  const r = await send("Runtime.evaluate", {
    expression: expr,
    returnByValue: true,
    awaitPromise: true,
    timeout: timeoutMs,
  });
  const dt = Date.now() - t0;
  if (r.exceptionDetails) {
    console.error("PAGE EXCEPTION:", JSON.stringify(r.exceptionDetails, null, 2));
    process.exit(3);
  }
  console.log(JSON.stringify({ durationMs: dt, result: r.result }, null, 2));
  if (events.length) {
    console.error("CDP EVENTS (last 5):", JSON.stringify(events.slice(-5)));
  }
} catch (e) {
  console.error("CDP ERROR:", e.message);
  process.exit(1);
} finally {
  ws.close();
  process.exit(0);
}