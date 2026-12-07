---
trigger: glob
globs:
  - "**/*.js"
  - "**/*.jsx"
  - "**/*.ts"
  - "**/*.tsx"
---

# JavaScript Linting

If the repository has an ESLint config (`eslint.config.js` or `.eslintrc*`), lint JS/TS files before completing changes.

<instructions>
1. After changing JS/TS files, run the project's lint command (`npm run lint`); autofix with `npm run lint:fix` or `npx eslint --fix`
2. Never disable lint rules globally or weaken the shared config without explicit user approval
3. When a finding is a verified false positive, suppress it inline with a justification: `// eslint-disable-next-line <rule> -- <reason>`
4. Prefer DOM APIs (`createElement`, `textContent`, `addEventListener`) over `innerHTML`/`insertAdjacentHTML`; when HTML injection is genuinely required, justify why the source is trusted
5. Group imports: external libraries, then internal modules, then relative paths
</instructions>
