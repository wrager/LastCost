import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";
import { parseArgs } from "node:util";

const toc = "LastCost/LastCost.toc";
const conventionalBaseline = "61e21ef5d17e8e1ffaaa37c09f4e72b520b7856f";
const preBaselineMinor = new Set([
  "ca153f318a1370e472c3afb671993eaa60c429f8",
  "6d412ca8045723e67b6206a18f286866a673aeed",
]);
const validVersion = /^(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}$/;
const conventionalHeader = /^(feat|fix|perf|refactor|docs|test|build|ci|chore)(?:\([a-z0-9][a-z0-9/-]*\))?(!)?:\s+\S/;
const impactRank = { none: 0, patch: 1, minor: 2, major: 3 };
const maxImpact = (a, b) => impactRank[a] >= impactRank[b] ? a : b;

function git(args, input) {
  return execFileSync("git", ["--no-replace-objects", ...args], { encoding: "utf8", input });
}

function hasCommit(rev) {
  try {
    git(["rev-parse", "--verify", "--quiet", "--end-of-options", rev + "^{commit}"]);
    return true;
  } catch (error) {
    if (error.status === 1 || error.status === 128) return false;
    throw error;
  }
}

export function readVersion(staged = false) {
  const read = path => staged ? git(["show", ":" + path]) : readFileSync(path, "utf8");
  const { version } = JSON.parse(read("package.json"));
  const fields = read(toc).split(/\r?\n/).filter(line => line.startsWith("## Version:"));
  const manifest = fields.length === 1 && fields[0].match(/^## Version: (\S+)$/)?.[1];
  if (typeof version !== "string" || !validVersion.test(version) || !validVersion.test(manifest)) {
    throw new Error("Invalid version in package.json or " + toc + ". Expected X.Y.Z.");
  }
  if (version !== manifest) throw new Error("Versions in package.json and " + toc + " do not match.");
  const lock = JSON.parse(read("package-lock.json"));
  if (lock.version !== version || lock.packages?.[""]?.version !== version) {
    throw new Error("Versions in package.json and package-lock.json do not match.");
  }
  return version;
}

export function compareVersions(a, b) {
  const left = a.split(".").map(Number);
  const right = b.split(".").map(Number);
  for (let i = 0; i < left.length; i++) {
    if (left[i] !== right[i]) return left[i] > right[i] ? 1 : -1;
  }
  return 0;
}

export function bumpVersion(base, impact) {
  const [major, minor, patch] = base.split(".").map(Number);
  if (impact === "major") return `${major + 1}.0.0`;
  if (impact === "minor") return `${major}.${minor + 1}.0`;
  if (impact === "patch") return `${major}.${minor}.${patch + 1}`;
  return base;
}

function releaseTags(...args) {
  return git(["tag", ...args]).split(/\r?\n/).filter(tag => tag.startsWith("v") && validVersion.test(tag.slice(1)));
}

function resolveTree(ref) {
  try {
    return git(["rev-parse", "--verify", "--quiet", ref + ":LastCost"]).trim();
  } catch (error) {
    if (error.status !== 1 && error.status !== 128) throw error;
  }
}

function subjectImpact(subject, label) {
  const match = subject.match(conventionalHeader);
  if (!match) {
    throw new Error(label + " must start with feat:, fix:, perf:, refactor:, docs:, test:, build:, ci: or chore:.");
  }
  if (match[2] === "!") return "major";
  if (match[1] === "feat") return "minor";
  return "none";
}

function messageSubject(path) {
  const editing = process.env.GIT_EDITOR !== ":";
  const cleanup = git(["config", "--get", "--default=default", "commit.cleanup"]).trim();
  let message = readFileSync(path, "utf8");
  const stripComments = cleanup === "strip" || (editing && cleanup === "default");
  if (cleanup === "scissors" || stripComments) {
    const scissors = git(["stripspace", "--comment-lines"], "------------------------ >8 ------------------------").trimEnd();
    const lines = message.split(/\r?\n/);
    const cut = lines.indexOf(scissors);
    if (cut >= 0) message = lines.slice(0, cut).join("\n");
  }
  if (stripComments) {
    message = git(["stripspace", "--strip-comments"], message);
  }
  return message.split(/\r?\n/).find(Boolean) ?? "";
}

function historyImpact(range) {
  const log = git(["log", "--no-merges", "--format=%H\t%s", range]).split(/\r?\n/).filter(Boolean);
  if (!log.length) return "none";
  const enforce = hasCommit(conventionalBaseline)
    ? new Set(git(["rev-list", "--no-merges", range, "^" + conventionalBaseline]).split(/\r?\n/).filter(Boolean))
    : null;
  let impact = "none";
  for (const line of log) {
    const tab = line.indexOf("\t");
    const id = line.slice(0, tab);
    const subject = line.slice(tab + 1);
    if (!enforce || enforce.has(id)) {
      impact = maxImpact(impact, subjectImpact(subject, "Commit " + id.slice(0, 7) + " subject"));
    } else if (preBaselineMinor.has(id)) {
      impact = maxImpact(impact, "minor");
    }
  }
  return impact;
}

export function latestReleaseVersion() {
  return releaseTags("--merged", "HEAD").map(tag => tag.slice(1)).sort(compareVersions).at(-1);
}

export function computeExpectedVersion() {
  const latest = latestReleaseVersion();
  if (!latest) return readVersion();
  const dirty = Boolean(git(["status", "--porcelain", "--untracked-files=all", "--", "LastCost"]));
  const changed = dirty || resolveTree("HEAD") !== resolveTree("refs/tags/v" + latest);
  const impact = historyImpact("refs/tags/v" + latest + "..HEAD");
  if (!changed && impact === "none") return latest;
  return bumpVersion(latest, maxImpact("patch", impact));
}

function checkVersion() {
  const { values } = parseArgs({
    options: {
      staged: { type: "boolean", default: false },
      metadata: { type: "boolean", default: false },
      message: { type: "string" },
      tag: { type: "string" },
      title: { type: "string" },
    },
    allowPositionals: false,
  });
  const staged = values.staged;
  if (values.metadata && (staged || values.message !== undefined || values.tag !== undefined || values.title !== undefined)) {
    throw new Error("Usage: check-version.mjs [--staged [--message <file>] | --metadata | --tag <ref> | --title <pr-title>]");
  }
  if (values.message !== undefined && !staged) {
    throw new Error("Usage: check-version.mjs --staged --message <file>");
  }
  if (values.tag !== undefined && (staged || values.title !== undefined)) {
    throw new Error("Usage: check-version.mjs --tag <ref>");
  }
  if (values.title !== undefined && staged) {
    throw new Error("Usage: check-version.mjs --title <pr-title>");
  }

  const version = readVersion(staged);
  if (values.metadata) return;

  if (values.tag !== undefined) {
    const tagName = values.tag.replace(/^refs\/tags\//, "");
    if (!tagName.startsWith("v") || !validVersion.test(tagName.slice(1))) {
      throw new Error("Invalid release tag " + values.tag + ". Expected vX.Y.Z.");
    }
    if (tagName.slice(1) !== version) {
      throw new Error("Tag " + tagName + " does not match version " + version +
        " in package.json and " + toc + ".");
    }
  }

  const merged = releaseTags("--merged", "HEAD").map(tag => tag.slice(1)).sort(compareVersions);
  const latest = merged.at(-1);
  if (latest && compareVersions(version, latest) < 0) {
    throw new Error("Version " + version + " is older than v" + latest + ".");
  }

  const stagedTree = staged ? git(["write-tree", "--prefix=LastCost/"]).trim() : undefined;
  function requireTree(ref, expected) {
    const tree = staged ? stagedTree : resolveTree("HEAD");
    const dirty = !staged && git(["status", "--porcelain", "--untracked-files=all", "--", "LastCost"]);
    if (!tree || dirty || tree !== expected) {
      throw new Error("Version " + version + " is already frozen at " + ref +
        ", but files in LastCost/ changed. Bump version with npm run version:set -- <patch|minor|X.Y.Z>.");
    }
  }
  for (const tag of releaseTags("--list")) {
    if (compareVersions(version, tag.slice(1)) === 0) {
      requireTree(tag, resolveTree("refs/tags/" + tag));
    }
  }

  const currentTag = merged.find(item => compareVersions(item, version) === 0);
  const prev = merged.filter(item => compareVersions(item, version) < 0).at(-1);

  if (staged) {
    if (values.message === undefined) return;
    const msgImpact = subjectImpact(messageSubject(values.message), "Commit subject");
    if (currentTag) {
      if (msgImpact !== "none") {
        throw new Error("Commit subject requires version " + bumpVersion(currentTag, msgImpact) +
          " and LastCost/ changes since v" + currentTag + ".");
      }
      return;
    }
    if (prev) {
      if (stagedTree === resolveTree("refs/tags/v" + prev)) {
        throw new Error("Version was bumped to " + version + ", but LastCost/ has no staged changes since v" + prev + ".");
      }
      const minVersion = bumpVersion(prev, maxImpact("patch", msgImpact));
      if (compareVersions(version, minVersion) < 0) {
        throw new Error("Commit subject requires at least version " + minVersion +
          " since v" + prev + " (found " + version + "). Run: npm run version:set -- " + minVersion);
      }
    }
    return;
  }

  if (currentTag) {
    let postImpact = historyImpact("refs/tags/v" + currentTag + "..HEAD");
    if (values.title !== undefined) {
      postImpact = maxImpact(postImpact, subjectImpact(values.title, "Pull request title"));
    }
    if (postImpact !== "none") {
      throw new Error("Changes since v" + currentTag + " require version " +
        bumpVersion(currentTag, postImpact) + " and LastCost/ updates.");
    }
  }

  if (prev) {
    const targetRef = currentTag ? "refs/tags/v" + currentTag : "HEAD";
    const dirty = !currentTag && Boolean(git(["status", "--porcelain", "--untracked-files=all", "--", "LastCost"]));
    if (!dirty && resolveTree(targetRef) === resolveTree("refs/tags/v" + prev)) {
      throw new Error("Version was bumped to " + version + ", but LastCost/ has no changes since v" + prev + ".");
    }
    let impact = maxImpact("patch", historyImpact("refs/tags/v" + prev + ".." + targetRef));
    if (!currentTag && values.title !== undefined) {
      impact = maxImpact(impact, subjectImpact(values.title, "Pull request title"));
    }
    const expected = bumpVersion(prev, impact);
    if (version !== expected) {
      throw new Error("Commits since v" + prev + " require version " + expected +
        " (found " + version + "). Run: npm run version:set -- " + expected);
    }
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  try {
    checkVersion();
  } catch (error) {
    console.error("Version check failed:", error.message);
    process.exitCode = 1;
  }
}
