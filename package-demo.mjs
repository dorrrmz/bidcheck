import { readFile, writeFile } from "node:fs/promises";

const templateURL = new URL("demo-template.html", import.meta.url);
const coreURL = new URL("dist/bidcheck-core.mjs", import.meta.url);
const outputURL = new URL("dist/bidcheck.html", import.meta.url);
const [template, core, license, coreLicense, coreNotice] = await Promise.all([
  readFile(templateURL, "utf8"),
  readFile(coreURL),
  readFile(new URL("LICENSE", import.meta.url), "utf8"),
  readFile(new URL("third-party/moonbit-core/LICENSE", import.meta.url), "utf8"),
  readFile(new URL("third-party/moonbit-core/NOTICE", import.meta.url), "utf8"),
]);

// An inline module can import this self-contained URL even when opened from disk.
// Keep the compiler's exports and its UTF-8 bytes intact.
const moduleURL = "data:text/javascript;base64," + core.toString("base64");
const { checkQuote } = await import(moduleURL);
if (typeof checkQuote !== "function") {
  throw new Error("编译产物缺少 checkQuote 导出。");
}
const marker = "__BIDCHECK_CORE_MODULE__";
if (template.split(marker).length !== 2) {
  throw new Error("页面模板必须包含一个 MoonBit 模块占位符。");
}
const licenses = [license, coreLicense, coreNotice].join("\n\n").replaceAll("&", "&amp;").replaceAll("<", "&lt;");
const page = template.replace(marker, moduleURL).replace("</body>", () =>
  `<details style="max-width:52rem;margin:2rem auto"><summary>开源许可</summary><pre style="white-space:pre-wrap">${licenses}</pre></details>\n</body>`);
await writeFile(outputURL, page, "utf8");
console.log("已生成 dist/bidcheck.html");
