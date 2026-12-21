import fs from "node:fs"
import path from "node:path"
import { fileURLToPath } from "node:url"

const pluginDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..")

// Evaluates one of the plugin's `.pragma library` files (plain ES5) and
// returns its top-level vars and functions, the way QML exposes them.
export function loadLib(filename) {
  const source = fs.readFileSync(path.join(pluginDir, filename), "utf8")
    .replace(/^\s*\.pragma\s+library\s*$/m, "")
  const names = [...source.matchAll(/^(?:var|function)\s+([A-Za-z_$][\w$]*)/gm)].map((m) => m[1])
  return new Function(`${source}\nreturn { ${names.join(", ")} }`)()
}
