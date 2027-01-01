import { readFileSync, writeFileSync } from "node:fs";

const next = process.argv[2];
if (process.argv.length !== 3 || !/^(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}$/.test(next ?? "")) {
  console.error("Usage: npm run version:set -- X.Y.Z");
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
