const fs = require("fs");
const path = require("path");
const os = require("os");
const ignore = require("ignore");

// --- Configuration ---
const DEBUG = false;

const rootDir = process.cwd();
const projectName = path.basename(rootDir);

const manualAiAgentDir = path.join(rootDir, "manual-ai-agent");
const outputFile = path.join(manualAiAgentDir, "output.json");

// --- Main Logic ---
const fileContentsMap = {};
const treeLines = [];
const collectedErrors = [];
let ig; // Declare ignore instance in a scope accessible by buildTree

/**
 * Recursively traverses directories to build the project context,
 * respecting the rules in the .scan_ignore file.
 * @param {string} dir - The directory to traverse.
 * @param {string} prefix - The prefix for drawing the tree structure.
 * @param {string} relativePath - The path relative to the root directory.
 */
function buildTree(dir, prefix = "", relativePath = "") {
  if (DEBUG) console.log(`[DEBUG] Traversing: ${dir}`);
  let items;
  try {
    items = fs.readdirSync(dir).sort();
  } catch (error) {
    console.error(`Could not read directory: ${dir}`, error);
    collectedErrors.push({
      path: dir,
      error: `Could not read directory: ${error.message}`,
    });
    return [];
  }

  const childrenNodes = [];

  // --- MODIFIED: Filter items using the ignore instance ---
  const visibleItems = items.filter((item) => {
    // Construct the path relative to the root for checking against ignore rules.
    const itemRelativePath = path.join(relativePath, item);
    // The `ignore` library handles path separators and directory matching automatically.
    return !ig.ignores(itemRelativePath);
  });

  visibleItems.forEach((item, index) => {
    const fullPath = path.join(dir, item);
    const itemRelativePath = path.join(relativePath, item);

    let stat;
    try {
      stat = fs.statSync(fullPath);
    } catch (error) {
      collectedErrors.push({
        path: fullPath,
        error: `Could not get stats: ${error.message}`,
      });
      return;
    }

    const isLast = index === visibleItems.length - 1;
    const connector = isLast ? "└── " : "├── ";
    const newPrefix = prefix + (isLast ? "    " : "│   ");

    if (stat.isDirectory()) {
      if (DEBUG)
        console.log(`[DEBUG] Processing directory: ${itemRelativePath}`);
      treeLines.push(`${prefix}${connector}${item}/`);
      // Pass the updated relative path to the recursive call
      const children = buildTree(fullPath, newPrefix, itemRelativePath);
      if (children.length > 0) {
        childrenNodes.push({ name: item, type: "directory", children });
      }
    } else {
      // It's a file. The old, separate exclusion checks are no longer needed.
      if (DEBUG) console.log(`[DEBUG] Processing file: ${itemRelativePath}`);
      treeLines.push(`${prefix}${connector}${item}`);
      childrenNodes.push({ name: item, type: "file" });
      try {
        const content = fs.readFileSync(fullPath, "utf8");
        // Use the absolute path as the key
        const jsonKey = fullPath;
        fileContentsMap[jsonKey] = content;
      } catch (error) {
        const jsonKey = fullPath;
        fileContentsMap[jsonKey] = `Error reading file: ${error.message}`;
        collectedErrors.push({
          path: jsonKey,
          error: `Could not read file: ${error.message}`,
        });
      }
    }
  });

  return childrenNodes;
}

// --- Execution ---
try {
  console.log(`Starting scan of '${rootDir}'...`);

  // --- NEW: Load and prepare the ignore rules from .scan_ignore ---
  ig = ignore();
  const ignoreFilePath = path.join(manualAiAgentDir, ".scan_ignore");

  if (fs.existsSync(ignoreFilePath)) {
    const ignoreFileContent = fs.readFileSync(ignoreFilePath, "utf8");
    ig.add(ignoreFileContent);
    console.log("Loaded exclusion rules from .scan_ignore");
  } else {
    console.warn(
      "Warning: .scan_ignore file not found. No files will be excluded."
    );
  }

  const rootChildren = buildTree(rootDir);

  if (
    Object.keys(fileContentsMap).length === 0 &&
    collectedErrors.length === 0
  ) {
    console.error(
      "\n❌ Error: No files were collected. The script did not find any content to process."
    );
    console.error(
      "   Please check your .scan_ignore file to ensure you aren't excluding everything."
    );
    process.exit(1);
  }

  const structureJson = {
    name: rootDir,
    type: "directory",
    children: rootChildren,
  };

  const finalJson = {
    Structure: `${rootDir}\n` + treeLines.join("\n"),
    StructureJSON: structureJson,
    ...fileContentsMap,
  };

  if (collectedErrors.length > 0) {
    finalJson.filesystem_errors = collectedErrors;
  }

  const outputDir = path.dirname(outputFile);
  fs.mkdirSync(outputDir, { recursive: true });
  fs.writeFileSync(outputFile, JSON.stringify(finalJson, null, 2));

  console.log(`\n✅ Success! Output written to ${outputFile}`);
  if (collectedErrors.length > 0) {
    console.warn(
      `   -> Note: ${collectedErrors.length} file system error(s) occurred. See "filesystem_errors" in the output.`
    );
  }
} catch (e) {
  console.error(
    "\n❌ An unexpected error occurred during script execution:",
    e
  );
  console.error(
    "The script had to stop, and the output file may be incomplete or empty."
  );
}
