import { readFileSync, writeFileSync } from "node:fs";
import { bumpVersion, computeExpectedVersion, latestReleaseVersion } from "./check-version.mjs";

const arg = process.argv[2];
let next = arg;
if (process.argv.length === 2) {
  next = computeExpectedVersion();
} else if (process.argv.length === 3 && ["patch", "minor", "major"].includes(arg)) {
  const base = latestReleaseVersion();
  if (!base) throw new Error("No merged release tag found; pass an explicit X.Y.Z version.");
  next = bumpVersion(base, arg);
} else if (process.argv.length !== 3 || !/^(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}$/.test(arg ?? "")) {
  console.error("Usage: npm run version:set [-- X.Y.Z | patch | minor | major]");
  process.exit(1);
}

for (const file of ["package.json", "package-lock.json"]) {
  const data = JSON.parse(readFileSync(file, "utf8"));
  data.version = next;
  if (data.packages?.[""]) data.packages[""].version = next;
  writeFileSync(file, JSON.stringify(data, null, 2) + "\n");
}

const tocPath = "LastCost/LastCost.toc";
const toc = readFileSync(tocPath, "utf8");
const updated = toc.replace(/^## Version: \S+$/m, "## Version: " + next);
if (!updated.includes("## Version: " + next)) {
  throw new Error("Missing ## Version: line in " + tocPath);
}
writeFileSync(tocPath, updated);
console.log("Version set to", next);
