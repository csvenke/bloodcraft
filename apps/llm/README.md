# llm

Effortless LLM-assisted developer workflows for the terminal.

## Install

```bash
nix profile add github:csvenke/bloodworks#llm
```

## Usage

```bash
llm commit                 # draft commit from staged changes (-a to amend, -p to print)
llm ask "your question"    # ask a question
llm gh pr                  # create or update a GitHub PR (requires gh)
```

## Configuration

Set one API key (checked in order):

| Variable | Provider | Model |
| --- | --- | --- |
| `OPENROUTER_API_KEY` | OpenRouter | `anthropic/claude-haiku-4.5` |
| `OPENCODE_ZEN_API_KEY` | OpenCode Zen | `claude-haiku-4-5` |
| `ANTHROPIC_API_KEY` | Anthropic | `claude-haiku-4-5` |
| `OPENAI_API_KEY` | OpenAI | `gpt-4o-mini` |
