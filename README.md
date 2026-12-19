# agent-sandbox

A realistic, disposable Linux dev machine with the major coding agents preinstalled, for testing tools,
skills, plugins and prompts on a **clean install**, with no history, settings, skills or sessions from earlier runs
that could bias the result.

| Agent | Command | Installed via |
| --- | --- | --- |
| Claude Code | `claude` | official installer (claude.ai) |
| Codex CLI | `codex` | official installer (chatgpt.com) |
| Pi | `pi` | official installer (pi.dev) |
| Antigravity CLI | `agy` | official installer (antigravity.google) |
| Hermes Agent | `hermes` | official installer (Nous Research) |

The machine itself looks like a normal developer laptop: Ubuntu 24.04, non-root `dev` user with sudo,
zsh + oh-my-zsh, git, git-lfs, GitHub CLI, Node 24, Python 3 + uv, Go, Rust, build-essential/cmake,
ripgrep, fd, fzf, bat, jq, yq, tmux, vim/neovim, sqlite3, Postgres/Redis clients, shellcheck and more
(see the [Dockerfile](Dockerfile)).

## Requirements

- Docker (Docker Desktop on Windows/macOS, or Docker Engine on Linux)
- Windows: PowerShell. macOS/Linux: PowerShell 7 (`pwsh`) can run the script, a bash port is not included.

## Quick start

```powershell
git clone https://github.com/dimitritholen/agent-sandbox.git
cd agent-sandbox
copy .env.example .env      # then fill in the keys you need
.\sandbox.cmd C:\projects\my-tool
```

The first run builds the image (several minutes, a few GB). After that a shell starts in a couple of seconds.
Use `sandbox.cmd` rather than `sandbox.ps1` if your PowerShell execution policy blocks scripts; it is a thin wrapper.

## Usage

```powershell
.\sandbox.cmd C:\projects\my-tool                 # fresh container, project mounted at ~/projects/my-tool
.\sandbox.cmd C:\projects\my-tool -ReadOnly       # same, project mounted read-only
.\sandbox.cmd                                     # fresh container, nothing mounted
.\sandbox.cmd . -Run 'claude --version'           # run one command and exit
.\sandbox.cmd -Build                              # rebuild the image
.\sandbox.cmd -Build -NoCache                     # rebuild and pick up the newest agent versions
```

Every run uses `docker run --rm`: when you exit, the container and everything in it is gone. Only the mounted
project keeps its changes.

### Persistent mode

For real development rather than testing, use a named volume over `/home/dev`:

```powershell
.\sandbox.cmd -Persist                  # logins, agent sessions, shell history, caches and ~/projects survive
.\sandbox.cmd -Persist -Name work       # a separate persistent environment
.\sandbox.cmd -Reset -Name work         # delete that environment
```

Clone repositories inside the container (`~/projects`) instead of bind-mounting from Windows: it is faster
and avoids line-ending and permission problems. The volume is seeded from the image on first use only, so a
rebuilt image does not update an existing volume. Either update the agents inside (for example `claude update`)
or `-Reset` and start over.

### When to use which

| Goal | Mode |
| --- | --- |
| Test a new tool, skill or plugin on a clean install | default (disposable) |
| Run an agent in a permissive mode with limited blast radius | default, mount only what is needed |
| Reproduce "does it work for a new user?" | default |
| Day-to-day development in Linux | `-Persist` |

## Configuration

Copy `.env.example` to `.env` and fill in what you need. Which agent reads which variable depends on the agent; check its docs. Only non-empty values are passed to the container,
as environment variables for that run. They are not written to disk or baked into the image.

| Variable | Purpose |
| --- | --- |
| `ANTHROPIC_API_KEY` | Anthropic API access |
| `OPENAI_API_KEY` | OpenAI API access |
| `GEMINI_API_KEY` | Google Gemini API access |
| `OPENROUTER_API_KEY` | OpenRouter API access (agents that support it) |
| `GH_TOKEN` | GitHub CLI (`gh`) |
| `GIT_AUTHOR_*`, `GIT_COMMITTER_*` | git identity in the container |

Subscription logins (`/login`, Google sign-in for `agy`) are not covered by `.env`. Repeat them per container,
or use `-Persist` to keep them.

## Security notes

- `.env` is git-ignored. Do not commit it and do not bake secrets into the Dockerfile.
- Give `GH_TOKEN` the minimum scopes and, ideally, a fine-grained token limited to the repositories you test with.
  Anything running in the container, including the agents, can use it.
- The mounted project is writable by the container unless you pass `-ReadOnly`. The rest of the host
  is not reachable.
- The image installs the agents with each vendor's `curl | bash` installer at build time, so a build trusts those
  endpoints. Read the Dockerfile before building if that matters for your environment.
- Agent versions are whatever was current at build time. Rebuild with `-Build -NoCache` to update.

## Known limitations

- Hermes' optional `cua-driver` (desktop computer use) fails to install headless because `libX11` is missing.
  The CLI itself works; run `hermes setup` once inside the container.
- The image is large (several GB) because it includes Node, Python, Go and Rust toolchains.
- Pi's npm package name has changed between releases (`@mariozechner/...` to `@earendil-works/...`); the
  Dockerfile uses the official installer to avoid depending on it.

## Files

| File | Purpose |
| --- | --- |
| `Dockerfile` | the dev machine |
| `sandbox.ps1` / `sandbox.cmd` | build, run, persist, reset |
| `.env.example` | template for your keys |

## License

MIT
