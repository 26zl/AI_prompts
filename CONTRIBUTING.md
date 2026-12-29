# Contributing

This page explains how the repository is organised, which checks a change must pass and how a change gets merged. The README's [Adding a prompt](README.md#adding-a-prompt) section has the skeleton a new prompt starts from.

## Layout

- `audits/`, `development/`, `operations/`, `prompting/`: one prompt per file. Each file is a complete, self-contained Markdown document: a level-1 title, then `## Settings`, `## Working environment`, `## Safety boundaries` and the working sections, ending with `## Report` (or `## Output` or `## Cover`).
- `evals/`: synthetic behavioural cases, the procedure for running them against models, and the recorded runs in `evals/results/`.
- `scripts/validate.sh`: structural checks. `scripts/test-validate.sh`: checks that the validator still rejects what it should. `scripts/export-skills.py`: exports the prompts as Agent Skills.
- `README.md`: links every prompt. The validator fails when a prompt is missing from it.
- `AGENTS.md`: what a coding agent needs to know to work here. `CLAUDE.md` only imports it.

## Checks

Run both from the repository root before opening a pull request:

```sh
scripts/validate.sh
bash scripts/test-validate.sh
```

CI (`.github/workflows/validate.yml`) runs the same two commands on every pull request and on pushes to `main`. `validate.sh` checks, for every prompt file:

- the first line is a level-1 title and the required sections exist;
- the `## Safety boundaries` block is identical to the one in the full project audit (`prompting/improve-prompt.md` has its own);
- no words in capitals for emphasis and no effort phrases such as "think hard", except in `prompting/`, where the prompts quote them;
- numbered items either restart at 1 or continue from the previous item;
- no trailing whitespace and no non-ASCII characters, except the star that marks quick-depth items and the Norwegian letters that appear in law names;
- the README links to the file, and every relative link in the README resolves;
- no secret-like strings in any Markdown file;
- the accessibility audit maps all 55 WCAG 2.2 A/AA criteria, and the check counts quoted in the README match the security audit.

`test-validate.sh` works in temporary copies of the repository. It confirms that the validator rejects a prompt without safety boundaries, a changed safety block, a broken README link, bad numbering, capitals for emphasis, an effort phrase, a missing or duplicate WCAG criterion and a synthetic secret marker, without echoing the marker. It also exports every prompt as a skill, checks the table that the export writes in the target's README, and confirms that the export refuses a prompt that is missing from the `SKILLS` table.

Neither script runs a model. Passing checks mean the structure is right, not that the prompt works; behaviour is checked with the [evaluation procedure](evals/README.md) and the cases in `evals/cases.md`.

## Writing a prompt

- Plain Markdown with no vendor-specific syntax, so the prompt works in any chat and any coding agent.
- Say what must be true at the end, what evidence shows it and how much checking is enough. Leave the method open, and prescribe an order only where it protects something or where a smaller model needs the structure.
- Every line should change what a model does. Leave out general advice, effort phrases and corrections of mistakes that current models no longer make.
- A safety rule may stand twice: in the safety block, and in the rules next to the work it applies to. A smaller model can lose the first one by the time it writes the answer, so do not remove such a rule as a repetition unless the cases show that it can go.
- Give what the answer must not miss its own item in the report or output section. As a sentence in the method, a smaller model skips it more often: in the [recorded runs](evals/results/2026-12-29-claude-5-family.md) that decided whether an old bug, a failure rate and the reason for a safety rule were reported.
- Give the reason for a rule that looks arbitrary, so that a model can tell where it does not apply.
- Keep the `## Safety boundaries` block identical to the one in the other prompts; copy it from any audit.
- Make the prompt work with and without project access: say what the AI should ask for when it cannot see the project.
- Findings cite evidence; anything unverifiable is marked, not guessed.
- Write the prompt in English; `Report language` in the settings is what changes the output language.
- When you add, rename or remove a prompt, update the README tables and the `SKILLS` table in `scripts/export-skills.py`. The export refuses to run when the prompt files and that table disagree.

### Where the wording advice comes from

The collection was last compared with published advice on 28 December 2026: [Getting the most out of Opus 5.6](https://claude.dev/blog/getting-the-most-out-of-opus-5-6/), [Boris Cherny's tips](https://x.com/bcherny/status/2135821781680509089), [Rethinking Claude Code best practices](https://claude.dev/blog/rethinking-claude-code-best-practices/) and OpenAI's [best practices for Codex](https://developers.openai.com/codex/learn/best-practices). Compare again when a new generation of models arrives, because advice for one generation can hold the next one back. Take over only what should also hold for other vendors' models, and test it with the cases.

## Changing a prompt

1. Edit the file, or create a new one from the README skeleton.
2. Run the result through `prompting/improve-prompt.md`.
3. Evaluate the relevant cases from `evals/cases.md` with at least two different models, following `evals/README.md`. Record the prompt revision, models, settings and outcomes in `evals/results/`; cases you did not run stay "Not run".
4. Run `scripts/validate.sh` and `bash scripts/test-validate.sh`.
5. Open a pull request against `main`. Say what changed and why, how it was checked and how to undo it, and include the evaluation record when behaviour changed.

A change to `scripts/validate.sh` that alters what is accepted or rejected needs a matching case in `scripts/test-validate.sh`. `scripts/export-skills.py` uses only the Python standard library; keep it that way.

## Exporting the skills

The collection is distributed as Agent Skills through [universal-agent-skills](https://github.com/26zl/universal-agent-skills). After a prompt change is merged here, run the export from a clean checkout of `main` into a checkout of that repository and open a pull request there with the result:

```sh
scripts/export-skills.py <path-to-universal-agent-skills>
```

For every prompt the script writes `skills/<name>/SKILL.md` (frontmatter from the `SKILLS` table, then the converted prompt body) and `skills/<name>/agents/openai.yaml`. The conversion replaces references to prompt paths with skill names, adds the note that text given with the invocation overrides the settings, and rewrites the placeholders that only make sense when pasting a prompt. The skill name is the file name; `development/review-code.md` is called that, rather than `code-review`, because `code-review` is a built-in Claude Code command.

The script also keeps each exported skill's line in that repository's `.codex-plugin/plugin.json` `defaultPrompt` list and the table between the `ai-prompts` markers in its `README.md` in step, removes skills whose prompt no longer exists, and writes `ai-prompts.lock` with this repository's commit and the exported skill names. An export from uncommitted changes records the commit with a `-dirty` suffix, which universal-agent-skills' CI rejects, and that CI also fails when its generated files differ from what the recorded commit exports. A weekly job there opens an issue when `main` here has changes that are not exported yet.

## Commits and pull requests

- Commit subjects are imperative and explain what changed; use the body for why. There is no prefix convention.
- One topic per pull request, with CI green. The maintainer reviews and merges.
- There are no releases: `main` is what people use and what the skills are exported from.

## Questions and problems

Open an [issue](https://github.com/26zl/AI_prompts/issues) for a mistake in a prompt, a false positive in the validator or a suggestion. For anything security-related, see [SECURITY.md](SECURITY.md).
