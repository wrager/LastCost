import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";

const toc = "LastCost/LastCost.toc";
const staged = process.argv[2] === "--staged";
const git = (...args) => execFileSync("git", ["--no-replace-objects", ...args], { encoding: "utf8" });
const read = path => staged ? git("show", ":" + path) : readFileSync(path, "utf8");

const validVersion = /^(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}$/;

function readVersion() {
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

function compareVersions(a, b) {
  const left = a.split(".").map(Number);
  const right = b.split(".").map(Number);
  for (let i = 0; i < left.length; i++) {
    if (left[i] !== right[i]) return left[i] > right[i] ? 1 : -1;
  }
  return 0;
}

function releaseTags(...args) {
  return git("tag", ...args).split(/\r?\n/).filter(tag => tag.startsWith("v") && validVersion.test(tag.slice(1)));
}

function resolveTree(ref) {
  try {
    return git("rev-parse", "--verify", "--quiet", ref + ":LastCost").trim();
  } catch (error) {
    if (error.status !== 1) throw error;
  }
}

function checkVersion() {
  const mode = process.argv[2];
  const metadata = mode === "--metadata";
  const tagArg = mode === "--tag" ? process.argv[3] : undefined;
  if (mode === "--tag" ? process.argv.length !== 4 : process.argv.length !== (staged || metadata ? 3 : 2)) {
    throw new Error("Usage: check-version.mjs [--staged | --metadata | --tag <ref>]");
  }
  const version = readVersion();
  if (metadata) return;
  if (tagArg !== undefined) {
    const tagName = tagArg.replace(/^refs\/tags\//, "");
    if (!tagName.startsWith("v") || !validVersion.test(tagName.slice(1))) {
      throw new Error("Invalid release tag " + tagArg + ". Expected vX.Y.Z.");
    }
    if (tagName.slice(1) !== version) {
      throw new Error("Tag " + tagName + " does not match version " + version +
        " in package.json and " + toc + ".");
    }
  }
  const releases = releaseTags("--merged", "HEAD").map(tag => tag.slice(1)).sort(compareVersions);
  const latest = releases.at(-1);
  if (latest && compareVersions(version, latest) < 0) {
    throw new Error("Version " + version + " is older than v" + latest + ".");
  }

  function requireTree(ref, expected) {
    const tree = staged ? git("write-tree", "--prefix=LastCost/").trim() : resolveTree("HEAD");
    const dirty = !staged && git("status", "--porcelain", "--untracked-files=all", "--", "LastCost");
    if (!tree || dirty || tree !== expected) {
      throw new Error("Version " + version + " is already frozen at " + ref +
        ", but files in LastCost/ changed. Bump version in package.json, package-lock.json and " + toc + ".");
    }
  }
  for (const tag of releaseTags("--list")) {
    if (compareVersions(version, tag.slice(1)) === 0) {
      requireTree(tag, resolveTree("refs/tags/" + tag));
    }
  }
}

try {
  checkVersion();
} catch (error) {
  console.error("Version check failed:", error.message);
  process.exitCode = 1;
}
