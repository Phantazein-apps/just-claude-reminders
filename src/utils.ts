import { execFile } from "node:child_process";
import { fileURLToPath } from "node:url";

const HELPER_PATH = fileURLToPath(
  new URL("../bin/reminders-helper", import.meta.url)
);

/**
 * Run a command in the EventKit helper. EventKit sees every list, including
 * shared lists and lists inside groups, which the Reminders scripting
 * dictionary (JXA/AppleScript) silently omits.
 */
export async function runHelper<T>(
  command: string,
  args: Record<string, unknown> = {}
): Promise<T> {
  const payload = JSON.stringify(
    Object.fromEntries(Object.entries(args).filter(([, v]) => v !== undefined))
  );
  return new Promise((resolve, reject) => {
    execFile(
      HELPER_PATH,
      [command, payload],
      { timeout: 60_000, maxBuffer: 20 * 1024 * 1024 },
      (error, stdout, stderr) => {
        if (error) {
          reject(new Error(stderr.trim() || error.message));
          return;
        }
        try {
          resolve(JSON.parse(stdout) as T);
        } catch {
          reject(new Error(`Unexpected helper output: ${stdout.slice(0, 200)}`));
        }
      }
    );
  });
}

function escapeJS(str: string): string {
  return JSON.stringify(str).slice(1, -1);
}

/**
 * EventKit has no public "flagged" property, so flags are set through the
 * scripting dictionary. Returns false when the reminder lives in a list the
 * scripting dictionary cannot see.
 */
export async function setFlagged(id: string, flagged: boolean): Promise<boolean> {
  const script = `
    var rems = Application("Reminders").reminders.whose({id: {"=": "x-apple-reminder://${escapeJS(id)}"}});
    if (rems.length === 0) { "false"; } else { rems[0].flagged = ${flagged}; "true"; }
  `;
  return new Promise((resolve) => {
    execFile(
      "osascript",
      ["-l", "JavaScript", "-e", script],
      { timeout: 60_000 },
      (error, stdout) => resolve(!error && stdout.trim() === "true")
    );
  });
}
