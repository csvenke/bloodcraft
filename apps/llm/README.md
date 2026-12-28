# llm

Effortless LLM-assisted developer workflows for the terminal, rewritten in [Blood](https://github.com/anomalyco/blood).

## Installation

### Nix

```bash
nix profile add github:csvenke/bloodworks#llm
```

Or run directly:

```bash
nix run github:csvenke/bloodworks#llm -- --help
```

## Usage

### Generate a commit message

Stage your changes and run:

```bash
llm commit
```

To amend the previous commit:

```bash
llm commit -a
```

### Ask a question

```bash
llm ask "How do I find files by content recursively in bash?"
```

### Create or update a GitHub pull request

Requires the [`gh`](https://cli.github.com/) CLI:

```bash
llm gh pr
```

## Requirements

- `git` on `PATH` (for `llm commit` and `llm gh pr`)
- [`gh`](https://cli.github.com/) on `PATH` (for `llm gh pr`)

> **Privacy note:** `llm commit` and `llm gh pr` send your git diffs and branch names, and `llm ask` sends your question, to whichever third-party LLM provider you configure below.

## Configuration

Set one of the following environment variables (checked in order):

| Variable | Provider | Model |
| --- | --- | --- |
| `OPENROUTER_API_KEY` | OpenRouter | `anthropic/claude-haiku-4.5` |
| `OPENCODE_ZEN_API_KEY` | OpenCode Zen | `claude-haiku-4-5` |
| `ANTHROPIC_API_KEY` | Anthropic | `claude-haiku-4-5` |
| `OPENAI_API_KEY` | OpenAI | `gpt-4o-mini` |
