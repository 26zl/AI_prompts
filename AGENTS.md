# Working in this repository

Markdown prompts that people paste into chats and coding agents, also exported as Agent Skills to [universal-agent-skills](https://github.com/26zl/universal-agent-skills). There is no application to run: the wording is the product. [CONTRIBUTING.md](CONTRIBUTING.md) has the rules for writing a prompt; this file holds what is easy to miss.

## Commands

Run both from the repository root before you finish:

```sh
scripts/validate.sh
bash scripts/test-validate.sh
```

## What the files do not show

- The `## Safety boundaries` block is identical in every prompt except `prompting/improve-prompt.md`. Change it in all of them in the same edit; the validator compares them with `audits/full-project-audit.md`.
- `scripts/export-skills.py` replaces the sentences listed in `EXACT`. If you reword one of them in a prompt, update the list too, or the export stops.
- A new, renamed or removed prompt needs its row in `README.md` and its entry in `SKILLS` in the export script.
- `README.md` states how many checks the security audit has, and the full project audit points to some of them by number. Extend an existing item rather than renumbering the list.
- The skills in universal-agent-skills are generated from `main` after a merge. Do not edit them there, and do not export uncommitted changes into it.

## Checking a change

The scripts check structure, not behavior. When a change in wording should change what a model does:

1. Pick the cases in `evals/cases.md` that cover it, and one where the right answer is to hold back or say Not verified. Add a case if none fits.
2. Follow `evals/README.md`: a fresh conversation for each case, at least two different models, and nothing but the prompt, the settings and the Input block as input.
3. Save what you observed under `evals/results/`, failures included. A case that was not run stays Not run.

## Boundaries

- The repository is public. Use synthetic data in prompts, cases and results, without private names or paths.
- Commit, push and open pull requests only when asked. `main` is protected, and the maintainer merges.
- Do not loosen a check, an expected result or the safety block to make a change pass, and do not remove a safety rule because the block says the same. Propose that separately, with the reason.

## Review

The worst failure here is wording that makes a model act outside its permission, reveal a secret or report something as verified that it did not check. Look for that first, then for parts of a prompt that contradict each other, then for text that could go without changing the result.
