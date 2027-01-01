import { spawnSync } from "node:child_process";
import { lstatSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { checkSnapshot, checkText } from "./language-policy.mjs";

const utf8 = new TextDecoder("utf-8", { fatal: true, ignoreBOM: true });
const objectId = /^(?:[0-9a-f]{40}|[0-9a-f]{64})$/;
const commitHeader = /^([0-9a-f]{40}|[0-9a-f]{64})(?: \(from (?:[0-9a-f]{40}|[0-9a-f]{64})\))?$/;
const verifiedBaseline = "887fc9e8a0213bc492e0ca7e33a2d2bd930bdd18";
const gitEnv = { ...process.env, GIT_NO_LAZY_FETCH: "1" };
const objectCache = new Map();

function git(args, input, allowFailure = false) {
  const result = spawnSync("git", ["--no-replace-objects", ...args], {
    input,
    maxBuffer: 64 * 1024 * 1024,
    env: gitEnv,
  });
  if (result.error) throw result.error;
  if (result.status !== 0) {
    if (allowFailure) return null;
    throw new Error("git " + args[0] + " failed. Check the revision and repository history.");
  }
  return result.stdout;
}

function withContext(label, check, separator = ": ") {
  try {
    return check();
  } catch (error) {
    throw new Error(label + separator + error.message);
  }
}

function readObjects(ids) {
  const unique = [...new Set(ids)].filter(id => !objectCache.has(id));
  if (!unique.length) return;
  const out = git(["cat-file", "--batch"], unique.join("\n") + "\n");
  let offset = 0;
  for (const expected of unique) {
    const lineEnd = out.indexOf(0x0a, offset);
    if (lineEnd < 0) throw new Error("Truncated git cat-file output");
    const [id, type, rawSize] = utf8.decode(out.subarray(offset, lineEnd)).split(" ");
    const size = Number(rawSize);
    const start = lineEnd + 1;
    const end = start + size;
    if (id !== expected || (type !== "blob" && type !== "commit") ||
        !Number.isInteger(size) || size < 0 || out[end] !== 0x0a) {
      throw new Error("Unable to read git object " + expected);
    }
    objectCache.set(id, { type, bytes: out.subarray(start, end) });
    offset = end + 1;
  }
  if (offset !== out.length) throw new Error("Unexpected trailing git cat-file output");
}

function getObject(id, expectedType) {
  const entry = objectCache.get(id);
  if (!entry || entry.type !== expectedType) throw new Error("Missing " + expectedType + " " + id);
  return entry.bytes;
}

function validateEntry(mode, id, path, valid) {
  if (mode === "120000") throw new Error(path + ": Symbolic links are not supported");
  if (!["100644", "100755"].includes(mode) || !valid || !objectId.test(id)) {
    throw new Error(path + ": unmerged or unsupported entry");
  }
  return [path, id];
}

function checkEntries(entries) {
  const files = new Map();
  for (const [path, id] of entries) {
    if (!files.has(path)) files.set(path, getObject(id, "blob"));
  }
  checkSnapshot(files);
}

function checkStaged() {
  const parts = utf8.decode(git(["ls-files", "--stage", "--full-name", "-z", "--", ":/"])).split("\0");
  const entries = [];
  for (const entry of parts) {
    if (!entry) continue;
    const tab = entry.indexOf("\t");
    const [mode, id, stage] = entry.slice(0, tab).split(" ");
    entries.push(validateEntry(mode, id, entry.slice(tab + 1), tab >= 0 && stage === "0"));
  }
  readObjects(entries.map(([, id]) => id));
  checkEntries(entries);
}

function checkWorktree() {
  const root = utf8.decode(git(["rev-parse", "--show-toplevel"])).replace(/\r?\n$/, "");
  const listing = git(["ls-files", "--cached", "--others", "--exclude-standard", "--full-name", "-z", "--", ":/"]);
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

function hasCommit(rev) {
  return git(["rev-parse", "--verify", "--quiet", "--end-of-options", rev + "^{commit}"], undefined, true) !== null;
}

function checkHistory(ref, base) {
  if (git(["rev-parse", "--is-shallow-repository"]).toString().trim() !== "false") {
    throw new Error("Cannot check shallow history. Fetch the full repository first.");
  }
  const tip = git(["rev-parse", "--verify", "--end-of-options", ref + "^{commit}"]).toString().trim();
  const revisions = [tip];
  if (base && !/^0+$/.test(base) && hasCommit(base)) revisions.push("^" + base + "^{commit}");
  if (hasCommit(verifiedBaseline)) revisions.push("^" + verifiedBaseline);
  const ids = git(["rev-list", ...revisions, "--"]).toString().split("\n").filter(Boolean);
  if (!ids.length) return;

  const commits = new Map(ids.map(id => [id, []]));
  const diff = git(["diff-tree", "--stdin", "--always", "-r", "-z", "--diff-filter=ACMRT", "-m", "--root"],
    ids.join("\n") + "\n");
  const parts = utf8.decode(diff).split("\0");
  const blobIds = [];
  let current;
  for (let i = 0; i < parts.length; i++) {
    const entry = parts[i];
    if (!entry) continue;
    if (!entry.startsWith(":")) {
      const match = entry.match(commitHeader);
      if (!match || !commits.has(match[1])) throw new Error("Unexpected diff-tree header: " + entry);
      current = commits.get(match[1]);
      continue;
    }
    if (!current) throw new Error("Missing diff-tree commit header");
    const [, mode, , id, status = ""] = entry.slice(1).split(" ");
    const path = parts[i += status.startsWith("R") || status.startsWith("C") ? 2 : 1];
    const validated = validateEntry(mode, id, path, Boolean(path));
    current.push(validated);
    blobIds.push(id);
  }

  readObjects([...ids, ...blobIds]);
  for (const [id, entries] of commits) {
    withContext("commit " + id, () => {
      const commit = getObject(id, "commit");
      const separator = commit.indexOf("\n\n");
      if (separator < 0) throw new Error("Invalid commit header");
      checkText(utf8.decode(commit.subarray(separator + 2)));
    });
    withContext(id, () => checkEntries(entries), " ");
  }
}

function checkPush() {
  for (const line of utf8.decode(readFileSync(0)).split(/\r?\n/)) {
    if (!line) continue;
    const [local, tip, remote, base, extra] = line.split(" ");
    if (!local || !remote || !objectId.test(tip) || !objectId.test(base) || extra !== undefined) {
      throw new Error("Invalid pre-push input");
    }
    if (/^0+$/.test(tip)) continue;
    withContext("local ref", () => checkText(local));
    withContext("remote ref", () => checkText(remote));
    checkHistory(tip, base);
  }
}

function checkMessage(path) {
  const editing = process.env.GIT_EDITOR !== ":";
  const cleanup = git(["config", "--get", "--default=default", "commit.cleanup"]).toString().trim();
  let message = utf8.decode(readFileSync(path));
  const stripComments = cleanup === "strip" || (editing && cleanup === "default");
  if (cleanup === "scissors" || stripComments) {
    const scissors = git(["stripspace", "--comment-lines"], "------------------------ >8 ------------------------");
    const lines = message.split(/\r?\n/);
    const cut = lines.indexOf(utf8.decode(scissors).trimEnd());
    if (cut >= 0) message = lines.slice(0, cut).join("\n");
  }
  if (stripComments) {
    message = utf8.decode(git(["stripspace", "--strip-comments"], message));
  }
  checkText(message);
}

function main([mode, arg, extra]) {
  if (extra === undefined) {
    if (mode === "worktree" && arg === undefined) return withContext("worktree", checkWorktree, " ");
    if (mode === "message" && arg) return withContext("commit message", () => checkMessage(arg));
    if (mode === "branch" && arg) return withContext("branch", () => checkText(arg));
    if (mode === "history") return checkHistory(arg ?? "HEAD");
    if (mode === "pre-push" && arg === undefined) return checkPush();
    if (mode === "staged" && arg === undefined) return withContext("index", checkStaged, " ");
  }
  throw new Error("Usage: check-language.mjs worktree | staged | message <file> | branch <name> | pre-push | history [ref]");
}

try {
  main(process.argv.slice(2));
} catch (error) {
  const safe = error.message.replace(/[^\x20-\x7e]/gu, char => "\\u{" + char.codePointAt(0).toString(16) + "}");
  console.error("Language check failed:", safe);
  process.exitCode = 1;
}
