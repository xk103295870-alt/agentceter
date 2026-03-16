import { spawn } from "node:child_process";
import { createWriteStream } from "node:fs";
import { mkdir, readFile } from "node:fs/promises";
import { join, resolve } from "node:path";
import process from "node:process";

const root = resolve(process.cwd());
const runtimeDir = join(root, "runtime");
const port = Number.parseInt(process.env.UI_SMOKE_PORT ?? "4516", 10);
const waitMs = Number.parseInt(process.env.UI_SMOKE_WAIT_MS ?? "15000", 10);
const logFile = join(runtimeDir, `ui-smoke-${port}.log`);

async function main(): Promise<void> {
  await mkdir(runtimeDir, { recursive: true });

  const logStream = createWriteStream(logFile, { flags: "w" });
  const child = spawn(process.execPath, ["--import", "tsx", "scripts/dev-ui.ts"], {
    cwd: root,
    env: {
      ...process.env,
      UI_MODE: "true",
      UI_PORT: String(port),
    },
    stdio: ["ignore", "pipe", "pipe"],
    windowsHide: true,
  });

  child.stdout.pipe(logStream);
  child.stderr.pipe(logStream);

  const cleanup = () => {
    if (!child.killed) {
      child.kill();
    }
  };

  process.on("SIGINT", () => {
    cleanup();
    process.exit(130);
  });
  process.on("SIGTERM", () => {
    cleanup();
    process.exit(143);
  });
  process.on("exit", cleanup);

  try {
    await waitForUi(port, waitMs);

    const [home, docs] = await Promise.all([
      fetchText(`http://127.0.0.1:${port}/`),
      fetchText(`http://127.0.0.1:${port}/?section=docs&lang=en`),
    ]);

    assertMatch(home, /OpenClaw Control Center/i, "home page missing title marker");
    assertMatch(docs, /OpenClaw Control Center|Documents|Memory|Docs/i, "docs page missing expected markers");

    console.log(`UI smoke passed on http://127.0.0.1:${port}`);
  } finally {
    cleanup();
    await new Promise((resolveClose) => {
      if (child.exitCode !== null) {
        resolveClose(undefined);
        return;
      }
      child.once("exit", () => resolveClose(undefined));
      setTimeout(() => resolveClose(undefined), 3000);
    });
    logStream.end();
  }
}

async function waitForUi(portNumber: number, timeoutMs: number): Promise<void> {
  const deadline = Date.now() + timeoutMs;
  let lastError = "server not ready";

  while (Date.now() < deadline) {
    try {
      const response = await fetch(`http://127.0.0.1:${portNumber}/`);
      if (response.ok) {
        return;
      }
      lastError = `unexpected status ${response.status}`;
    } catch (error) {
      lastError = error instanceof Error ? error.message : String(error);
    }
    await sleep(1000);
  }

  let logTail = "";
  try {
    logTail = await readFile(logFile, "utf8");
  } catch {
    // ignore log read failure
  }

  throw new Error(
    `UI smoke failed: server did not become ready within ${timeoutMs}ms. Last error: ${lastError}.\n${logTail}`,
  );
}

async function fetchText(url: string): Promise<string> {
  const response = await fetch(url);
  if (!response.ok) {
    throw new Error(`Request failed for ${url}: ${response.status}`);
  }
  return response.text();
}

function assertMatch(text: string, pattern: RegExp, message: string): void {
  if (!pattern.test(text)) {
    throw new Error(message);
  }
}

function sleep(ms: number): Promise<void> {
  return new Promise((resolveSleep) => setTimeout(resolveSleep, ms));
}

void main().catch((error) => {
  console.error(error instanceof Error ? error.message : String(error));
  process.exitCode = 1;
});
