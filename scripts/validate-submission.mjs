#!/usr/bin/env node
/**
 * OpenStore — submission validator (dependency-free, Node 18+).
 *
 * Validates submissions/<slug>.store.md files (filename rules + frontmatter)
 * against schema/store-manifest.schema.json using a small built-in YAML
 * subset parser (flat keys, one nesting level for `release`, inline and
 * block lists, `#` comments).
 *
 * Usage:
 *   node scripts/validate-submission.mjs --all [--json]
 *   node scripts/validate-submission.mjs <file.store.md> [more ...] [--json]
 *
 * Exit codes:
 *   0 — every checked file passed
 *   1 — at least one file failed validation
 *   2 — usage error or internal error (e.g. schema missing)
 *
 * Contract: docs/MANIFEST_SPEC.md
 */

import { existsSync, readFileSync, readdirSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const SCHEMA_PATH = path.join(ROOT, 'schema', 'store-manifest.schema.json');
const SUBMISSIONS_DIR = path.join(ROOT, 'submissions');

const ID_EXT = '.store.md';
const UPDATE_EXT = '.update.yaml';
const TEMPLATE_FILE = 'TEMPLATE.store.md'; // doc-only file: frontmatter validated, filename slug rule skipped
const SLUG_RE = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
const IMAGE_EXT_RE = /\.(png|jpe?g|webp)$/i;

// `<slug>.update.yaml` contract — keep in sync with backend/src/domain/update_file.ts
const UPDATE_TYPES = ['new-release', 'new-commit'];
const UPDATE_FIELDS = new Set(['githubURL', 'type']);
const GITHUB_URL_RE = /^https:\/\/github\.com\/[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+\/?$/;

// ---------------------------------------------------------------------------
// YAML subset parser
// ---------------------------------------------------------------------------

/**
 * Remove a trailing `#` comment from a value, respecting quotes and bracket
 * depth so `#` inside URLs, strings or [lists] is preserved.
 */
function stripInlineComment(text) {
  let inSingle = false;
  let inDouble = false;
  let depth = 0;
  for (let i = 0; i < text.length; i++) {
    const c = text[i];
    if (inSingle) {
      if (c === "'") inSingle = false;
      continue;
    }
    if (inDouble) {
      if (c === '\\') i++;
      else if (c === '"') inDouble = false;
      continue;
    }
    if (c === "'") inSingle = true;
    else if (c === '"') inDouble = true;
    else if (c === '[') depth++;
    else if (c === ']') depth--;
    else if (c === '#' && depth === 0 && (i === 0 || /\s/.test(text[i - 1]))) {
      return text.slice(0, i);
    }
  }
  return text;
}

/** Parse a single scalar token (plain, "double quoted" or 'single quoted'). */
function parseScalar(raw, lineNo, errors) {
  const s = raw.trim();
  if (s.startsWith('"')) {
    for (let i = 1; i < s.length; i++) {
      if (s[i] === '\\') {
        i++;
        continue;
      }
      if (s[i] === '"') {
        const rest = s.slice(i + 1).trim();
        if (rest !== '') errors.push(`line ${lineNo}: unexpected text after quoted value: "${rest}"`);
        return s
          .slice(1, i)
          .replace(/\\(["\\nrt])/g, (_m, g) => ({ '"': '"', '\\': '\\', n: '\n', r: '\r', t: '\t' })[g]);
      }
    }
    errors.push(`line ${lineNo}: unterminated double-quoted value`);
    return s;
  }
  if (s.startsWith("'")) {
    for (let i = 1; i < s.length; i++) {
      if (s[i] === "'") {
        if (s[i + 1] === "'") {
          i++;
          continue;
        }
        const rest = s.slice(i + 1).trim();
        if (rest !== '') errors.push(`line ${lineNo}: unexpected text after quoted value: "${rest}"`);
        return s.slice(1, i).replace(/''/g, "'");
      }
    }
    errors.push(`line ${lineNo}: unterminated single-quoted value`);
    return s;
  }
  return s;
}

/** Parse an inline flow list: [a, b, "c d"]. Returns string[]. */
function parseFlowList(raw, lineNo, errors) {
  const s = raw.trim();
  if (!s.startsWith('[') || !s.endsWith(']')) {
    errors.push(`line ${lineNo}: malformed list — expected [item, item]`);
    return [];
  }
  const inner = s.slice(1, -1).trim();
  if (inner === '') return [];
  const parts = [];
  let buf = '';
  let inSingle = false;
  let inDouble = false;
  for (let i = 0; i < inner.length; i++) {
    const c = inner[i];
    if (inSingle) {
      buf += c;
      if (c === "'") inSingle = false;
      continue;
    }
    if (inDouble) {
      buf += c;
      if (c === '\\') {
        buf += inner[i + 1] ?? '';
        i++;
      } else if (c === '"') inDouble = false;
      continue;
    }
    if (c === "'") inSingle = true;
    else if (c === '"') inDouble = true;
    else if (c === ',') {
      parts.push(buf);
      buf = '';
      continue;
    }
    buf += c;
  }
  parts.push(buf);
  const items = [];
  for (const part of parts) {
    const t = part.trim();
    if (t === '') {
      errors.push(`line ${lineNo}: empty item in list`);
      continue;
    }
    items.push(parseScalar(t, lineNo, errors));
  }
  return items;
}

/** Parse the value part of a `key: ...` line: scalar or inline list. */
function parseValue(rest, lineNo, errors) {
  const s = rest.trim();
  if (s.startsWith('[')) return parseFlowList(s, lineNo, errors);
  return parseScalar(s, lineNo, errors);
}

const KEY_RE = /^([A-Za-z0-9_.-]+):(?:\s*(.*))?$/;

/**
 * Parse `--- ... ---` frontmatter into a plain object.
 * Returns { ok, data, body, errors }.
 */
function parseFrontmatter(text) {
  const lines = text.replace(/^\uFEFF/, '').split(/\r?\n/);
  let i = 0;
  while (i < lines.length && lines[i].trim() === '') i++;
  if (i >= lines.length || lines[i].trim() !== '---') {
    return { ok: false, data: null, body: '', errors: ['frontmatter must start with "---" on the first non-empty line'] };
  }
  i++;
  let end = -1;
  for (let j = i; j < lines.length; j++) {
    if (lines[j].trim() === '---') {
      end = j;
      break;
    }
  }
  if (end === -1) {
    return { ok: false, data: null, body: '', errors: ['frontmatter is never closed — add a closing "---" line'] };
  }

  const fmLines = lines.slice(i, end);
  const body = lines.slice(end + 1).join('\n');
  const parsed = parseYamlLines(fmLines, i + 1);
  return { ...parsed, body };
}

/**
 * Parse a block of `key: value` YAML lines (no --- fences) into a plain object.
 * `firstLineNo` is the 1-based line number of fmLines[0] in its source file.
 * Returns { ok, data, errors }.
 */
function parseYamlLines(fmLines, firstLineNo) {
  const errors = [];
  const data = {};

  let mode = 'root'; // 'root' | 'object' | 'list'
  let currentObj = null; // target object when mode === 'object'
  let currentList = null; // target array when mode === 'list'
  let pendingKey = null; // root key whose block value has not started yet

  for (let k = 0; k < fmLines.length; k++) {
    const raw = fmLines[k];
    const lineNo = firstLineNo + k; // 1-based line number in the file
    const trimmed = raw.trim();
    if (trimmed === '' || trimmed.startsWith('#')) continue;

    const lead = raw.match(/^[ \t]*/)[0];
    if (lead.includes('\t')) {
      errors.push(`line ${lineNo}: tabs are not allowed for indentation — use spaces`);
      continue;
    }
    const indent = lead.length;
    const content = raw.slice(indent);

    if (indent === 0) {
      // A root-level key closes any open block.
      if (pendingKey !== null) data[pendingKey] = null; // block was empty
      pendingKey = null;
      mode = 'root';
      currentObj = null;
      currentList = null;

      const m = content.match(KEY_RE);
      if (!m) {
        errors.push(`line ${lineNo}: expected "key: value" at the top level — got "${content}"`);
        continue;
      }
      const key = m[1];
      if (Object.hasOwn(data, key)) {
        errors.push(`line ${lineNo}: duplicate key "${key}"`);
        continue;
      }
      const rest = stripInlineComment(m[2] ?? '').trim();
      if (rest === '') {
        data[key] = null; // placeholder until children arrive
        pendingKey = key;
      } else {
        data[key] = parseValue(rest, lineNo, errors);
      }
      continue;
    }

    // Indented line — belongs to the currently open block.
    if (pendingKey !== null) {
      if (content.startsWith('-') && (content.length === 1 || content[1] === ' ' || content[1] === '\t')) {
        data[pendingKey] = [];
        currentList = data[pendingKey];
        mode = 'list';
      } else if (KEY_RE.test(content)) {
        data[pendingKey] = {};
        currentObj = data[pendingKey];
        mode = 'object';
      } else {
        errors.push(`line ${lineNo}: expected a list item ("- item") or a nested "key: value" under "${pendingKey}"`);
        pendingKey = null;
        mode = 'root';
        continue;
      }
      pendingKey = null;
    }

    if (mode === 'list') {
      if (!(content.startsWith('-') && (content.length === 1 || content[1] === ' '))) {
        errors.push(`line ${lineNo}: expected a list item starting with "- "`);
        continue;
      }
      const item = stripInlineComment(content.slice(1)).trim();
      if (item === '') {
        errors.push(`line ${lineNo}: empty list item`);
        continue;
      }
      if (item.startsWith('[')) {
        errors.push(`line ${lineNo}: nested lists are not supported`);
        continue;
      }
      currentList.push(parseScalar(item, lineNo, errors));
      continue;
    }

    if (mode === 'object') {
      const m = content.match(KEY_RE);
      if (!m) {
        errors.push(`line ${lineNo}: expected "key: value" — got "${content}"`);
        continue;
      }
      const key = m[1];
      if (Object.hasOwn(currentObj, key)) {
        errors.push(`line ${lineNo}: duplicate key "${key}"`);
        continue;
      }
      const rest = stripInlineComment(m[2] ?? '').trim();
      if (rest === '') {
        errors.push(`line ${lineNo}: "${key}" has no value — nested blocks deeper than one level are not supported`);
        currentObj[key] = null;
        continue;
      }
      currentObj[key] = parseValue(rest, lineNo, errors);
      continue;
    }

    errors.push(`line ${lineNo}: unexpected indentation — no parent key is open`);
  }

  if (pendingKey !== null) data[pendingKey] = null; // file ended with an empty block

  return { ok: errors.length === 0, data, errors };
}

// ---------------------------------------------------------------------------
// Minimal JSON-Schema (draft-07 subset) validator
// Supports: type, required, properties, additionalProperties(false),
// enum, pattern, minLength, minItems, items, anyOf.
// ---------------------------------------------------------------------------

function jsonType(value) {
  if (value === null) return 'null';
  if (Array.isArray(value)) return 'array';
  return typeof value; // string | number | boolean | object
}

function describeSchema(schema) {
  if (schema.enum) return `one of ${JSON.stringify(schema.enum)}`;
  if (schema.pattern) return `matching ${schema.pattern}`;
  if (schema.type) return Array.isArray(schema.type) ? schema.type.join(' or ') : schema.type;
  return 'a valid value';
}

function validateSchema(value, schema, loc, errors) {
  const at = loc === '' ? 'manifest' : loc;

  if (schema.anyOf) {
    for (const branch of schema.anyOf) {
      const branchErrors = [];
      validateSchema(value, branch, loc, branchErrors);
      if (branchErrors.length === 0) return;
    }
    errors.push(`${at}: ${JSON.stringify(value)} does not satisfy any allowed form (expected ${schema.anyOf
      .map(describeSchema)
      .join(' or ')})`);
    return;
  }

  if (schema.type) {
    const actual = jsonType(value);
    const expected = Array.isArray(schema.type) ? schema.type : [schema.type];
    if (!expected.includes(actual)) {
      errors.push(`${at}: expected ${expected.join(' or ')}, got ${actual} (${JSON.stringify(value)})`);
      return;
    }
  }

  if (schema.enum && !schema.enum.includes(value)) {
    errors.push(`${at}: ${JSON.stringify(value)} must be one of ${JSON.stringify(schema.enum)}`);
  }
  if (schema.pattern && typeof value === 'string' && !new RegExp(schema.pattern).test(value)) {
    errors.push(`${at}: ${JSON.stringify(value)} does not match ${schema.pattern}`);
  }
  if (typeof schema.minLength === 'number' && typeof value === 'string' && value.length < schema.minLength) {
    errors.push(`${at}: must not be empty`);
  }

  if (Array.isArray(value)) {
    if (typeof schema.minItems === 'number' && value.length < schema.minItems) {
      errors.push(`${at}: must have at least ${schema.minItems} item(s)`);
    }
    if (schema.items) {
      value.forEach((item, idx) => validateSchema(item, schema.items, `${at}[${idx}]`, errors));
    }
    return;
  }

  if (value !== null && typeof value === 'object') {
    for (const key of schema.required ?? []) {
      if (!Object.hasOwn(value, key)) errors.push(`${at}: missing required field "${key}"`);
    }
    const props = schema.properties ?? {};
    for (const [key, item] of Object.entries(value)) {
      if (Object.hasOwn(props, key)) {
        validateSchema(item, props[key], loc === '' ? key : `${loc}.${key}`, errors);
      } else if (schema.additionalProperties === false) {
        errors.push(`${at}: unknown field "${key}"`);
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Semantic checks (beyond the schema): filenames and image paths
// ---------------------------------------------------------------------------

function toDisplayPath(absPath) {
  const rel = path.relative(ROOT, absPath).split(path.sep).join('/');
  return rel.startsWith('..') ? absPath.split(path.sep).join('/') : rel;
}

function checkImagePath(value, field, errors, warnings) {
  if (typeof value !== 'string' || value === '') return;
  if (/^https?:\/\//i.test(value)) return; // remote URLs are not fetched at validation time
  if (path.isAbsolute(value) || value.startsWith('/') || /^[A-Za-z]:[\\/]/.test(value)) {
    errors.push(`${field}: "${value}" must be a repo-relative path (e.g. submissions/assets/<slug>/logo.png) or an http(s) URL`);
    return;
  }
  const abs = path.resolve(ROOT, value);
  if (abs !== ROOT && !abs.startsWith(ROOT + path.sep)) {
    errors.push(`${field}: "${value}" points outside the repository`);
    return;
  }
  if (!existsSync(abs)) {
    errors.push(
      `${field}: file not found in repo: "${value}" — relative image paths must exist (store images under submissions/assets/<slug>/)`
    );
    return;
  }
  if (!IMAGE_EXT_RE.test(value)) {
    warnings.push(`${field}: "${value}" — recommended image formats are PNG, JPG or WebP (≤1280px on the longest edge)`);
  }
}

function semanticChecks(data, errors, warnings) {
  if (data === null || typeof data !== 'object' || Array.isArray(data)) return;
  checkImagePath(data.logo, 'logo', errors, warnings);
  if (Array.isArray(data.screenshots)) {
    data.screenshots.forEach((shot, idx) => checkImagePath(shot, `screenshots[${idx}]`, errors, warnings));
  }
  const release = data.release;
  if (release !== null && typeof release === 'object' && !Array.isArray(release)) {
    if (release.linux === 'n' && Array.isArray(release.linux_formats) && release.linux_formats.length > 0) {
      warnings.push('release: linux_formats is ignored because linux is "n"');
    }
    if (release.linux === 'y' && !Array.isArray(release.linux_formats)) {
      warnings.push('release: linux is "y" but linux_formats is not set — the store will offer whatever Linux assets the GitHub Release contains');
    }
  }
}

// ---------------------------------------------------------------------------
// Per-file validation
// ---------------------------------------------------------------------------

function validateFile(absPath, schema) {
  const display = toDisplayPath(absPath);
  const result = { file: display, id: null, slug: null, status: 'pass', errors: [], warnings: [] };
  const { errors, warnings } = result;

  if (!existsSync(absPath)) {
    errors.push('file not found');
    result.status = 'fail';
    return result;
  }
  const base = path.basename(absPath);
  if (!base.endsWith(ID_EXT)) {
    errors.push(`not a submission file — expected a name like <slug>${ID_EXT} (got "${base}")`);
    result.status = 'fail';
    return result;
  }

  const id = base.slice(0, -ID_EXT.length);
  result.id = id;
  if (base === TEMPLATE_FILE) {
    // Doc-only template: frontmatter must be valid, but the filename is not a
    // slug, and the store backend must skip it (see docs/MANIFEST_SPEC.md).
  } else if (!SLUG_RE.test(id)) {
    errors.push(
      `invalid filename "${base}" — id must be lowercase letters, digits and single hyphens (e.g. my-app${ID_EXT}); got "${id}"`
    );
  } else {
    result.slug = id;
  }

  let text;
  try {
    text = readFileSync(absPath, 'utf8');
  } catch (err) {
    errors.push(`cannot read file: ${err.message}`);
    result.status = 'fail';
    return result;
  }

  const fm = parseFrontmatter(text);
  if (!fm.ok) {
    errors.push(...fm.errors.map((e) => `frontmatter: ${e}`));
  } else {
    validateSchema(fm.data, schema, '', errors);
    semanticChecks(fm.data, errors, warnings);
  }

  result.status = errors.length === 0 ? 'pass' : 'fail';
  return result;
}

/**
 * Validate a `<slug>.update.yaml` instant-refresh file.
 *
 * Rules (mirrored by backend/src/domain/update_file.ts):
 *   - filename is `<slug>.update.yaml` with a valid slug
 *   - exactly two fields: githubURL + type (type ∈ UPDATE_TYPES)
 *   - `<slug>.store.md` exists (update files only refresh existing listings)
 *   - githubURL equals the listing's `github` (an update file can never
 *     repoint a listing at a different repository)
 */
function validateUpdateFile(absPath) {
  const display = toDisplayPath(absPath);
  const result = { file: display, id: null, slug: null, status: 'pass', errors: [], warnings: [] };
  const { errors } = result;

  if (!existsSync(absPath)) {
    errors.push('file not found');
    result.status = 'fail';
    return result;
  }
  const base = path.basename(absPath);
  if (!base.toLowerCase().endsWith(UPDATE_EXT)) {
    errors.push(`not an update file — expected a name like <slug>${UPDATE_EXT} (got "${base}")`);
    result.status = 'fail';
    return result;
  }

  const slug = base.slice(0, -UPDATE_EXT.length);
  result.id = slug;
  if (!SLUG_RE.test(slug)) {
    errors.push(
      `invalid filename "${base}" — slug must be lowercase letters, digits and single hyphens (e.g. my-app${UPDATE_EXT}); got "${slug}"`
    );
    result.status = 'fail';
    return result;
  }
  result.slug = slug;

  let text;
  try {
    text = readFileSync(absPath, 'utf8');
  } catch (err) {
    errors.push(`cannot read file: ${err.message}`);
    result.status = 'fail';
    return result;
  }

  const parsed = parseYamlLines(text.replace(/^\uFEFF/, '').split(/\r?\n/), 1);
  if (!parsed.ok) {
    errors.push(...parsed.errors.map((e) => `yaml: ${e}`));
    result.status = 'fail';
    return result;
  }
  const data = parsed.data;

  const githubURL = data.githubURL;
  let normalizedGithub = null;
  if (typeof githubURL !== 'string' || githubURL.trim() === '') {
    errors.push('missing required field "githubURL"');
  } else if (!GITHUB_URL_RE.test(githubURL.trim().replace(/\/+$/, ''))) {
    errors.push(
      `githubURL: "${githubURL}" must be a full repository URL like https://github.com/owner/repo`
    );
  } else {
    normalizedGithub = githubURL.trim().replace(/\/+$/, '');
  }

  const type = data.type;
  if (typeof type !== 'string' || !UPDATE_TYPES.includes(type.trim())) {
    errors.push(`type: ${JSON.stringify(type)} must be one of ${JSON.stringify(UPDATE_TYPES)}`);
  }

  for (const key of Object.keys(data)) {
    if (!UPDATE_FIELDS.has(key)) errors.push(`unknown field "${key}" — allowed: githubURL, type`);
  }

  // Cross-check against the listing this file claims to refresh.
  const manifestPath = path.join(path.dirname(absPath), `${slug}.store.md`);
  if (!existsSync(manifestPath)) {
    errors.push(
      `no matching listing — submissions/${slug}.store.md does not exist (update files can only refresh an existing listing; add the listing via a normal PR first)`
    );
  } else if (normalizedGithub !== null) {
    const manifestText = readFileSync(manifestPath, 'utf8');
    const fm = parseFrontmatter(manifestText);
    if (fm.ok && typeof fm.data.github === 'string') {
      const manifestGithub = fm.data.github.trim().replace(/\/+$/, '');
      if (manifestGithub !== normalizedGithub) {
        errors.push(
          `githubURL: "${normalizedGithub}" does not match the listing's github "${manifestGithub}" — an update file can never repoint a listing at a different repository`
        );
      }
    }
  }

  result.status = errors.length === 0 ? 'pass' : 'fail';
  return result;
}

// ---------------------------------------------------------------------------
// CLI
// ---------------------------------------------------------------------------

function printUsage(stream) {
  stream.write(
    [
      'Usage:',
      '  node scripts/validate-submission.mjs --all [--json]',
      '  node scripts/validate-submission.mjs <file.store.md|file.update.yaml> [more ...] [--json]',
      '',
      'Options:',
      '  --all       Validate every submissions/*.store.md and submissions/*.update.yaml file',
      '  --json      Print machine-readable JSON instead of text',
      '  -h, --help  Show this help',
      '',
      'Exit codes: 0 = all passed, 1 = validation failure, 2 = usage/internal error',
      '',
    ].join('\n')
  );
}

function parseArgs(argv) {
  const out = { all: false, json: false, files: [], help: false, error: null };
  for (const arg of argv) {
    if (arg === '--all') out.all = true;
    else if (arg === '--json') out.json = true;
    else if (arg === '--help' || arg === '-h') out.help = true;
    else if (arg.startsWith('-')) out.error = `unknown option: ${arg}`;
    else out.files.push(arg);
  }
  if (!out.error && out.all && out.files.length > 0) {
    out.error = 'use either --all or explicit file paths, not both';
  }
  if (!out.error && !out.all && out.files.length === 0 && !out.help) {
    out.error = 'nothing to validate — pass file paths or --all';
  }
  return out;
}

function printHuman(results, schemaRel) {
  const lines = [];
  lines.push('OpenStore submission validation');
  lines.push(`  schema: ${schemaRel}`);
  lines.push('');
  for (const r of results) {
    lines.push(`${r.status.toUpperCase().padEnd(5)}  ${r.file}`);
    for (const e of r.errors) lines.push(`        - error: ${e}`);
    for (const w of r.warnings) lines.push(`        - warning: ${w}`);
  }
  const failed = results.filter((r) => r.status === 'fail').length;
  const warnings = results.reduce((n, r) => n + r.warnings.length, 0);
  lines.push('');
  lines.push(
    `${results.length - failed} passed, ${failed} failed${warnings > 0 ? `, ${warnings} warning(s)` : ''}`
  );
  return lines.join('\n') + '\n';
}

function main() {
  const args = parseArgs(process.argv.slice(2));
  if (args.help) {
    printUsage(process.stdout);
    process.exit(0);
  }
  if (args.error) {
    process.stderr.write(`error: ${args.error}\n\n`);
    printUsage(process.stderr);
    process.exit(2);
  }

  let schema;
  try {
    schema = JSON.parse(readFileSync(SCHEMA_PATH, 'utf8'));
  } catch (err) {
    process.stderr.write(`error: cannot read schema at ${toDisplayPath(SCHEMA_PATH)}: ${err.message}\n`);
    process.exit(2);
  }

  let targets;
  if (args.all) {
    if (!existsSync(SUBMISSIONS_DIR)) {
      process.stderr.write(`error: submissions directory not found at ${toDisplayPath(SUBMISSIONS_DIR)}\n`);
      process.exit(2);
    }
    targets = readdirSync(SUBMISSIONS_DIR)
      .filter((f) => f.endsWith(ID_EXT) || f.toLowerCase().endsWith(UPDATE_EXT))
      .sort()
      .map((f) => path.join(SUBMISSIONS_DIR, f));
    if (targets.length === 0) {
      process.stderr.write(`error: no *${ID_EXT} or *${UPDATE_EXT} files found in submissions/\n`);
      process.exit(1);
    }
  } else {
    targets = args.files.map((f) => path.resolve(process.cwd(), f));
  }

  const results = targets.map((t) =>
    path.basename(t).toLowerCase().endsWith(UPDATE_EXT)
      ? validateUpdateFile(t)
      : validateFile(t, schema)
  );
  const failed = results.filter((r) => r.status === 'fail').length;

  if (args.json) {
    process.stdout.write(
      JSON.stringify(
        {
          ok: failed === 0,
          checked: results.length,
          passed: results.length - failed,
          failed,
          results,
        },
        null,
        2
      ) + '\n'
    );
  } else {
    process.stdout.write(printHuman(results, toDisplayPath(SCHEMA_PATH)));
  }
  process.exit(failed > 0 ? 1 : 0);
}

main();


