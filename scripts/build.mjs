import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { lstatSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { unzipSync, zipSync } from "fflate";
import { checkIcon } from "./language-policy.mjs";
import { parseToc } from "./toc.mjs";

const addon = "LastCost";
const { version } = JSON.parse(readFileSync("package.json", "utf8"));
const sha256 = bytes => createHash("sha256").update(bytes).digest("hex");

function checkPackageMeta() {
  const metadata = readFileSync(".pkgmeta", "utf8").replace(/[ \t]+#.*$/gm, "");
  assert.match(metadata, /^package-as: LastCost$/m);
  assert.match(metadata, /^move-folders:\s+LastCost\/LastCost: LastCost$/m);
  assert.doesNotMatch(metadata, /^license-output:/m);
  const ignore = metadata.split(/^ignore:.*$/m)[1]?.split(/^[^\s#]/m)[0] ?? "";
  const ignored = new Set([...ignore.matchAll(/^[ \t]+-[ \t]+(.+)$/gm)]
    .map(([, path]) => path.trim().replace(/^["']|["']$/g, "").replace(/\/$/, "")));
  for (const path of ignored) {
    assert.ok(path !== "LICENSE" && path !== addon && !path.startsWith(addon + "/"), ".pkgmeta excludes " + path);
  }
  const tracked = execFileSync("git", ["ls-files", "-z"], { encoding: "utf8" });
  const roots = tracked.split("\0").filter(Boolean).map(path => path.split("/")[0]);
  for (const root of new Set([...roots, "dist", "node_modules"])) {
    if (root === addon || root === "LICENSE" || root.startsWith(".")) continue;
    assert.ok(ignored.has(root), "Missing .pkgmeta exclusion for " + root);
  }
}

function listFiles(path, files) {
  const stat = lstatSync(path);
  if (stat.isSymbolicLink()) throw new Error("Symbolic link: " + path);
  if (stat.isDirectory()) {
    for (const child of readdirSync(path)) listFiles(path + "/" + child, files);
  } else if (stat.isFile()) {
    files.add(path);
  } else {
    throw new Error("Expected regular file: " + path);
  }
}

function archiveFiles() {
  assert.match(version, /^\d+\.\d+\.\d+$/);
  const files = new Set();
  listFiles(addon, files);
  const toc = addon + ".toc";
  const manifest = readFileSync(join(addon, toc), "utf8");
  const lines = manifest.split(/\r?\n/);
  const fields = {
    Version: version, Interface: "16001", "X-License": "MIT",
    IconTexture: "Interface\\AddOns\\LastCost\\Icon",
  };
  for (const [key, value] of Object.entries(fields)) {
    const prefix = "## " + key + ":";
    assert.deepEqual(lines.filter(line => line.startsWith(prefix)), [prefix + " " + value], "Invalid TOC " + key);
  }
  checkIcon(readFileSync(join(addon, "Icon.tga")));
  const modules = parseToc(manifest).map(entry => entry.path);
  const paths = [toc, "Icon.tga", ...modules].map(name => addon + "/" + name);
  assert.ok(paths.every(path => files.delete(path)) && !files.size, "Unexpected addon contents");
  const entries = new Map(paths.map(path => [path, path]));
  entries.set(addon + "/LICENSE", "LICENSE");
  return entries;
}

checkPackageMeta();
const files = {};
for (const [path, source] of archiveFiles()) {
  const bytes = readFileSync(source);
  if (path !== addon + "/Icon.tga" && bytes.includes(0x0d)) {
    throw new Error("Unexpected carriage return in " + source + ". Use LF instead of CRLF or CR.");
  }
  files[path] = bytes;
}

// ZIP timestamps use local time, so a fixed UTC instant would vary across time zones.
const zip = zipSync(files, { level: 9, mtime: new Date(2000, 0, 1) });
const extracted = unzipSync(zip);
assert.deepEqual(Object.keys(extracted), Object.keys(files));
for (const [path, bytes] of Object.entries(files)) {
  assert.ok(bytes.equals(extracted[path]), path);
  console.log("PASS", path);
}

rmSync("dist", { recursive: true, force: true });
mkdirSync("dist", { recursive: true });
const output = "dist/" + addon + "-" + version + ".zip";
writeFileSync(output, zip);
console.log("SHA256", sha256(zip), output);
