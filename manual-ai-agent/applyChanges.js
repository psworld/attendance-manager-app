// applyChanges.js
// Description: Reads a JSON file with absolute file paths and applies the modifications.
//              Includes a security check to ensure changes are only applied within the project directory.
// Usage: node applyChanges.js <path_to_ai_output.json>

const fs = require("fs");
const path = require("path");

// --- CONFIGURATION ---
const PROJECT_ROOT = process.cwd();
const AI_OUTPUT_FILE =
  process.argv[2] ||
  path.join(PROJECT_ROOT, "manual-ai-agent", "ai-output.json");

// --- MAIN LOGIC ---
function main() {
  console.log(`🚀 Starting file modification process...`);
  console.log(`- Using instruction file: ${AI_OUTPUT_FILE}`);
  console.log(`- Project root directory: ${PROJECT_ROOT}\n`);

  // Step 1: Load and parse the instruction file
  let changes;
  try {
    if (!fs.existsSync(AI_OUTPUT_FILE)) {
      throw new Error(`Input file not found: ${AI_OUTPUT_FILE}`);
    }
    const input = fs.readFileSync(AI_OUTPUT_FILE, "utf8");
    changes = JSON.parse(input);
  } catch (error) {
    console.error(
      `\x1b[31m[FATAL] Error reading or parsing ${AI_OUTPUT_FILE}: ${error.message}\x1b[0m`
    );
    process.exit(1);
  }

  // Step 2: Handle AI-reported errors before proceeding
  if (changes.length === 1 && changes[0].action === "error") {
    console.warn(
      `\x1b[33m[AI ERROR] The AI returned an error: ${changes[0].content}\x1b[0m`
    );
    console.log("No changes have been applied.");
    process.exit(0);
  }

  // Step 3: Pre-flight validation of all changes
  const validationErrors = validateChanges(changes);
  if (validationErrors.length > 0) {
    console.error(
      `\x1b[31m[VALIDATION FAILED] Found ${validationErrors.length} invalid change instruction(s):\x1b[0m`
    );
    validationErrors.forEach((error) => console.error(`- ${error}`));
    process.exit(1);
  }

  // Step 4: Apply all changes and collect any failures
  const failures = [];
  for (const change of changes) {
    try {
      applyChange(change);
    } catch (error) {
      failures.push({ file: change.file, reason: error.message });
    }
  }

  // Step 5: Report the final summary
  if (failures.length > 0) {
    console.error(
      `\n\x1b[31m❌ Process finished with ${failures.length} error(s):\x1b[0m`
    );
    failures.forEach((failure) => {
      console.error(`- File: ${failure.file}\n  Error: ${failure.reason}`);
    });
    process.exit(1);
  } else {
    console.log(
      `\n\x1b[32m✅ All ${changes.length} changes applied successfully!\x1b[0m`
    );
  }
}

/**
 * Validates the structure of the change objects.
 * @param {Array<Object>} changes - The array of change instructions.
 * @returns {Array<string>} A list of validation error messages.
 */
function validateChanges(changes) {
  const errors = [];
  if (!Array.isArray(changes)) {
    return ["The input file is not a valid JSON array."];
  }
  changes.forEach((change, index) => {
    if (!change.file || !change.action) {
      errors.push(
        `Change #${index + 1} is missing "file" or "action" property.`
      );
    }
    if (
      (change.action === "create" || change.action === "update") &&
      typeof change.content !== "string"
    ) {
      errors.push(
        `Change #${index + 1} for file "${
          change.file
        }" requires a "content" string.`
      );
    }
  });
  return errors;
}

/**
 * Applies a single file change to the filesystem.
 * @param {Object} change - The change instruction object.
 */
function applyChange(change) {
  const absPath = path.normalize(change.file); // Normalize path for consistency (e.g., C:/ vs C:\)

  // --- SECURITY CHECK ---
  // Ensure the path is within the project's root directory.
  const relativePath = path.relative(PROJECT_ROOT, absPath);
  if (relativePath.startsWith("..") || path.isAbsolute(relativePath)) {
    throw new Error(
      `Security Violation: Attempted to modify file outside of the project root directory.`
    );
  }

  const dir = path.dirname(absPath);

  console.log(
    `\nApplying: [${change.action.toUpperCase()}] on ${relativePath}`
  );
  if (change.reason) {
    console.log(`  Reason: ${change.reason}`);
  }

  switch (change.action) {
    case "create":
    case "update":
      fs.mkdirSync(dir, { recursive: true });
      fs.writeFileSync(absPath, change.content);
      console.log(`  \x1b[32m-> Wrote ${relativePath}\x1b[0m`);
      break;

    case "delete":
      if (fs.existsSync(absPath)) {
        fs.unlinkSync(absPath);
        console.log(`  \x1b[31m-> Deleted ${relativePath}\x1b[0m`);
      } else {
        console.log(
          `  \x1b[33m-> Skipped delete, file not found: ${relativePath}\x1b[0m`
        );
      }
      break;

    default:
      throw new Error(`Unsupported action: "${change.action}"`);
  }
}

main();
