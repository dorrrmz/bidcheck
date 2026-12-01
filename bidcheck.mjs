#!/usr/bin/env node
import { createReadStream } from 'node:fs';
import { createInterface } from 'node:readline';
import { checkQuote } from './dist/bidcheck-core.mjs';

const [inputPath, ...extra] = process.argv.slice(2);
if (extra.length || inputPath === '--help') {
  console.error('用法：node bidcheck.mjs [报价.jsonl|-]  （省略文件时读取标准输入）');
  process.exit(extra.length ? 1 : 0);
}

let exitCode = 0;
let lineNumber = 0;
let hasRecords = false;

// JSON.parse keeps only the last duplicate key. Inspect keys in the original
// validated JSON so a repeated amount cannot disappear from the audit.
function repeatedRootKey(line) {
  const seen = new Set();
  let depth = 0;
  for (const match of line.matchAll(/("(?:\\.|[^"\\])*")(\s*:)?|([\[\]{}])/g)) {
    const [, quoted, colon, bracket] = match;
    if (bracket) {
      depth += bracket === '{' || bracket === '[' ? 1 : -1;
    } else if (depth === 1 && colon) {
      const key = JSON.parse(quoted);
      if (seen.has(key)) return key;
      seen.add(key);
    }
  }
}

const input = inputPath && inputPath !== '-' ? createReadStream(inputPath, 'utf8') : process.stdin;
try {
  for await (const line of createInterface({input, crlfDelay: Infinity})) {
    lineNumber++;
    if (!line.trim()) continue;
    hasRecords = true;
    let row;
    try {
      row = JSON.parse(line);
    } catch {
      console.error(`第 ${lineNumber} 行不是合法 JSON`);
      exitCode = 1;
      continue;
    }
    const duplicate = repeatedRootKey(line);
    if (duplicate !== undefined) {
      console.error(`第 ${lineNumber} 行字段重复：${JSON.stringify(duplicate)}`);
      exitCode = 1;
      continue;
    }
    if (!row || typeof row.page !== 'string' || !row.page.trim() ||
        typeof row.original !== 'string' || typeof row.entered !== 'string') {
      console.error(`第 ${lineNumber} 行需要 page、original、entered 三个文本字段`);
      exitCode = 1;
      continue;
    }
    const result = JSON.parse(checkQuote(row.original, row.entered));
    console.log(JSON.stringify({line: lineNumber, page: row.page, ...result}));
    if (exitCode === 0 && result.status !== '一致') exitCode = 2;
  }
  if (!hasRecords) {
    console.error('输入为空，没有可核对的报价记录');
    exitCode = 1;
  }
} catch (error) {
  console.error(`无法完成读取：${error.message}`);
  exitCode = 1;
}
process.exitCode = exitCode;
