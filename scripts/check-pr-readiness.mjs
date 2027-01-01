import { readFileSync } from "node:fs";

function escapeAnnotation(text) {
  return text.replace(/%/g, "%25").replace(/\r/g, "%0D").replace(/\n/g, "%0A");
}

export function collectBlockers(pr) {
  const blockers = [];
  const title = String(pr?.title ?? "").trim();
  if (/^(?:\[\s*(?:wip|blocker|blocked)\b|(?:wip|blocker|blocked)\s*:)/i.test(title)) {
    blockers.push("Title marks pull request as incomplete: " + title);
  }

  const rawBody = String(pr?.body ?? "").replace(/<!--[\s\S]*?-->/g, "");
  let fence = null;
  let inManualSection = false;
  let manualItemCount = 0;

  for (const rawLine of rawBody.split(/\r?\n/)) {
    const fenceMatch = rawLine.match(/^\s*(`{3,}|~{3,})/);
    if (fence) {
      if (fenceMatch && fenceMatch[1][0] === fence[0] && fenceMatch[1].length >= fence.length &&
          /^\s*(?:`{3,}|~{3,})\s*$/.test(rawLine)) {
        fence = null;
      }
      continue;
    }
    if (fenceMatch) {
      fence = fenceMatch[1];
      continue;
    }

    const heading = rawLine.match(/^\s*#{1,6}\s+(.+?)\s*#*\s*$/);
    if (heading) {
      if (inManualSection && manualItemCount === 0) {
        blockers.push("Manual check section has no verified - [x] items");
      }
      inManualSection = /^(?:manual checks?|blockers?)$/i.test(heading[1]);
      if (inManualSection) manualItemCount = 0;
      continue;
    }

    const unchecked = rawLine.match(/^\s*(?:[-*+]|\d+[.)])\s+\[ \]\s*(.*)$/);
    if (unchecked) {
      if (inManualSection) manualItemCount++;
      blockers.push("Unchecked task: " + (unchecked[1].trim() || "(empty checkbox)"));
      continue;
    }

    const checked = rawLine.match(/^\s*(?:[-*+]|\d+[.)])\s+\[[xX]\]\s*(.*)$/);
    if (checked) {
      if (inManualSection) manualItemCount++;
      continue;
    }

    if (inManualSection) {
      const bullet = rawLine.match(/^\s*(?:[-*+]|\d+[.)])\s+(.+)$/);
      if (bullet) {
        manualItemCount++;
        blockers.push("Unverified manual check (use - [x] once verified): " + bullet[1].trim());
      }
    }
  }

  if (inManualSection && manualItemCount === 0) {
    blockers.push("Manual check section has no verified - [x] items");
  }
  return blockers;
}

async function loadOpenPullRequests() {
  const explicitPath = process.argv[2];
  if (explicitPath) {
    const payload = JSON.parse(readFileSync(explicitPath, "utf8"));
    return payload.pull_request ? [payload.pull_request] : [payload];
  }

  const eventName = process.env.GITHUB_EVENT_NAME;
  if (eventName === "pull_request") {
    if (!process.env.GITHUB_EVENT_PATH) {
      throw new Error("Missing GITHUB_EVENT_PATH for pull_request event");
    }
    const payload = JSON.parse(readFileSync(process.env.GITHUB_EVENT_PATH, "utf8"));
    return payload.pull_request ? [payload.pull_request] : [];
  }

  if (eventName === "push") {
    const ref = process.env.GITHUB_REF ?? "";
    if (!ref.startsWith("refs/heads/") || ref === "refs/heads/main") return [];
    const branch = ref.slice("refs/heads/".length);
    const repo = process.env.GITHUB_REPOSITORY ?? "";
    const owner = repo.split("/")[0];
    const token = process.env.GITHUB_TOKEN;
    if (!repo || !owner) throw new Error("Missing GITHUB_REPOSITORY for push event");
    if (!token) {
      if (process.env.GITHUB_ACTIONS === "true") {
        throw new Error("Missing GITHUB_TOKEN for pull request readiness check");
      }
      return [];
    }
    const apiUrl = process.env.GITHUB_API_URL ?? "https://api.github.com";
    const url = apiUrl + "/repos/" + repo + "/pulls?state=open&head=" +
      encodeURIComponent(owner + ":" + branch);
    const response = await fetch(url, {
      headers: {
        Accept: "application/vnd.github+json",
        Authorization: "Bearer " + token,
        "X-GitHub-Api-Version": "2022-11-28",
      },
    });
    if (!response.ok) {
      throw new Error("Failed to query open pull requests: HTTP " + response.status);
    }
    return await response.json();
  }

  return [];
}

try {
  const pulls = await loadOpenPullRequests();
  let blocked = false;
  for (const pr of pulls) {
    const label = pr?.number ?? "PR";
    for (const blocker of collectBlockers(pr)) {
      blocked = true;
      if (process.env.GITHUB_ACTIONS === "true") {
        console.error("::error title=Open PR blocker (#" + label + ")::" + escapeAnnotation(blocker));
      } else {
        console.error("Open PR blocker (#" + label + "): " + blocker);
      }
    }
  }
  if (blocked) process.exitCode = 1;
} catch (error) {
  console.error("Pull request readiness check failed:", error.message);
  process.exitCode = 1;
}
