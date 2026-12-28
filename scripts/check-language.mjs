import { execFile, spawnSync } from "node:child_process";
import { lstatSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { checkSnapshot, checkText } from "./language-policy.mjs";

const utf8 = new TextDecoder("utf-8", { fatal: true, ignoreBOM: true });
const objectId = /^(?:[0-9a-f]{40}|[0-9a-f]{64})$/;
const verifiedBaseline = "3086ca5898d14c41cb8dfd757ab97cc84872bd20";
const gitEnv = { ...process.env, GIT_NO_LAZY_FETCH: "1" };
const blobCache = new Map();
let active = 0;
const queue = [];

function gitSync(args, input) {
  const result = spawnSync("git", ["--no-replace-objects", ...args], {
    input,
    maxBuffer: 64 * 1024 * 1024,
    env: gitEnv,
  });
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error("git " + args[0] + " failed. Check the revision and repository history.");
  return result.stdout;
}

function git(args) {
  return new Promise((resolve, reject) => {
    const run = () => {
      active++;
      execFile("git", ["--no-replace-objects", ...args], {
        encoding: "buffer",
        maxBuffer: 64 * 1024 * 1024,
        env: gitEnv,
      }, (error, stdout) => {
        active--;
        queue.shift()?.();
        if (!error) return resolve(stdout);
        if (typeof error.code === "string") return reject(error);
        reject(new Error("git " + args[0] + " failed. Check the revision and repository history."));
      });
    };
    if (active < 32) run();
    else queue.push(run);
  });
}

const readBlob = id => {
  if (!blobCache.has(id)) blobCache.set(id, git(["cat-file", "blob", id]));
  return blobCache.get(id);
};

async function withContext(label, check, separator = ": ") {
  try {
    return await check();
  } catch (error) {
    throw new Error(label + separator + error.message);
  }
}

async function checkGitSnapshot(listing) {
  const parts = utf8.decode(listing).split("\0");
  const entries = [];
  for (let i = 0; i < parts.length; i++) {
    const entry = parts[i];
    if (!entry) continue;
    let mode, id, path, valid;
    if (entry.startsWith(":")) {
      const [, nextMode, , nextId, status = ""] = entry.slice(1).split(" ");
      mode = nextMode;
      id = nextId;
      path = parts[i += status.startsWith("R") || status.startsWith("C") ? 2 : 1];
      valid = Boolean(path);
    } else {
      const tab = entry.indexOf("\t");
      const [stageMode, stageId, stage] = entry.slice(0, tab).split(" ");
      mode = stageMode;
      id = stageId;
      path = entry.slice(tab + 1);
      valid = tab >= 0 && stage === "0";
    }
    if (mode === "120000") throw new Error(path + ": Symbolic links are not supported");
    if (!["100644", "100755"].includes(mode) || !valid || !objectId.test(id)) {
      throw new Error(path + ": unmerged or unsupported entry");
    }
    entries.push([path, readBlob(id)]);
  }
  const files = new Map();
  for (const [path, pending] of entries) {
    const bytes = await pending;
    if (!files.has(path)) files.set(path, bytes);
  }
  checkSnapshot(files);
}

function checkWorktree() {
  const root = utf8.decode(gitSync(["rev-parse", "--show-toplevel"])).replace(/\r?\n$/, "");
  const listing = gitSync(["ls-files", "--cached", "--others", "--exclude-standard", "--full-name", "-z", "--", ":/"]);
  const files = new Map();
  for (const path of utf8.decode(listing).split("\0")) {
    if (!path) continue;
    let file = root;
    let stat;
    try {
      for (const part of path.split("/")) {
        file = join(file, part);
        stat = lstatSync(file, { throwIfNoEntry: false });
        if (!stat) break;
        if (stat.isSymbolicLink()) throw new Error("Symbolic links are not supported");
      }
      if (stat) {
        if (!stat.isFile()) throw new Error("Expected a regular file");
        files.set(path, readFileSync(file));
      }
    } catch (error) {
      throw new Error(path + ": " + error.message);
    }
  }
  checkSnapshot(files);
}

async function hasCommit(rev) {
  try {
    await git(["rev-parse", "--verify", "--quiet", "--end-of-options", rev + "^{commit}"]);
    return true;
  } catch {
    return false;
  }
}

async function checkHistory(ref, base) {
  const [shallow, tip, hasBaseline, hasBase] = await Promise.all([
    git(["rev-parse", "--is-shallow-repository"]),
    git(["rev-parse", "--verify", "--end-of-options", ref + "^{commit}"]),
    hasCommit(verifiedBaseline),
    base && !/^0+$/.test(base) ? hasCommit(base) : false,
  ]);
  if (shallow.toString().trim() !== "false") {
    throw new Error("Cannot check shallow history. Fetch the full repository first.");
  }
  const revisions = [tip.toString().trim()];
  if (hasBase) revisions.push("^" + base + "^{commit}");
  if (hasBaseline) revisions.push("^" + verifiedBaseline);
  const ids = (await git(["rev-list", ...revisions, "--"])).toString().split("\n").filter(Boolean);
  const loaded = ids.map(id => ({
    id,
    commit: git(["cat-file", "commit", id]),
    diff: git(["diff-tree", "-r", "-z", "--no-commit-id", "--diff-filter=ACMRT", "-m", "--root", id]),
  }));
  await Promise.all(loaded.map(async item => {
    await withContext("commit " + item.id, async () => {
      const commit = await item.commit;
      const separator = commit.indexOf("\n\n");
      if (separator < 0) throw new Error("Invalid commit header");
      checkText(utf8.decode(commit.subarray(separator + 2)));
    });
    await withContext(item.id, async () => checkGitSnapshot(await item.diff), " ");
  }));
}

async function checkPush() {
  for (const line of utf8.decode(readFileSync(0)).split(/\r?\n/)) {
    if (!line) continue;
    const [local, tip, remote, base, extra] = line.split(" ");
    if (!local || !remote || !objectId.test(tip) || !objectId.test(base) || extra !== undefined) {
      throw new Error("Invalid pre-push input");
    }
    if (/^0+$/.test(tip)) continue;
    await withContext("local ref", () => checkText(local));
    await withContext("remote ref", () => checkText(remote));
    await checkHistory(tip, base);
  }
}

function checkMessage(path) {
  const editing = process.env.GIT_EDITOR !== ":";
  const cleanup = gitSync(["config", "--get", "--default=default", "commit.cleanup"]).toString().trim();
  let message = utf8.decode(readFileSync(path));
  const stripComments = cleanup === "strip" || (editing && cleanup === "default");
  if (cleanup === "scissors" || stripComments) {
    const scissors = gitSync(["stripspace", "--comment-lines"], "------------------------ >8 ------------------------");
    const lines = message.split(/\r?\n/);
    const cut = lines.indexOf(utf8.decode(scissors).trimEnd());
    if (cut >= 0) message = lines.slice(0, cut).join("\n");
  }
  if (stripComments) {
    message = utf8.decode(gitSync(["stripspace", "--strip-comments"], message));
  }
  checkText(message);
}

async function main([mode, arg, extra]) {
  if (extra === undefined) {
    if (mode === "worktree" && arg === undefined) return withContext("worktree", checkWorktree, " ");
    if (mode === "message" && arg) return withContext("commit message", () => checkMessage(arg));
    if (mode === "branch" && arg) return withContext("branch", () => checkText(arg));
    if (mode === "history") return checkHistory(arg ?? "HEAD");
    if (mode === "pre-push" && arg === undefined) return checkPush();
    if (mode === "staged" && arg === undefined) {
      return withContext("index", () => checkGitSnapshot(gitSync(["ls-files", "--stage", "--full-name", "-z", "--", ":/"])), " ");
    }
  }
  throw new Error("Usage: check-language.mjs worktree | staged | message <file> | branch <name> | pre-push | history [ref]");
}

try {
  await main(process.argv.slice(2));
} catch (error) {
  const safe = error.message.replace(/[^\x20-\x7e]/gu, char => "\\u{" + char.codePointAt(0).toString(16) + "}");
  console.error("Language check failed:", safe);
  process.exitCode = 1;
}
