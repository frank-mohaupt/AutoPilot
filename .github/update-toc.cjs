const fs = require("node:fs/promises");
const path = require("node:path");

async function prepare(_config, { cwd, nextRelease }) {
  const toc = path.join(cwd, "AutoPilot.toc");
  const contents = await fs.readFile(toc, "utf8");
  const versionLine = /^(## Version:[ \t]*)\d+\.\d+\.\d+(?=\r?$)/gm;

  if ([...contents.matchAll(versionLine)].length !== 1) {
    throw new Error("AutoPilot.toc must contain one MAJOR.MINOR.PATCH version.");
  }

  const updated = contents.replace(versionLine, (_, prefix) => prefix + nextRelease.version);
  if (updated !== contents) {
    await fs.writeFile(toc, updated);
  }
}

module.exports = { prepare };
