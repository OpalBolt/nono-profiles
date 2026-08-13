# nono-profiles

nono sandbox profiles for AI coding agents (pi, Claude Code, GitHub Copilot, opencode).

## Structure

Each agent profile extends the official registry pack profile plus a shared
`git-auth` profile:

```
copilot   extends linux-host-compat    + git-auth  (self-contained — official pack is macOS-only)
claude    extends nolabs-ai/claude      + git-auth
pi        extends nolabs-ai/pi         + git-auth
opencode  extends nolabs-ai/opencode   + git-auth
```

The official packs already bundle the agent-specific filesystem scope and the
node/rust/python runtimes. The local profiles add:

- `git-auth` — git HTTPS auth via PATs (see below), plus gh/nix/rtk grants
- `go_runtime` and `unlink_protection` groups
- copilot: full runtime set, copilot config dirs, and `/dev/ptmx` (PTY allocation for the bash tool)
- opencode: read access to `~/git/personal/Personal-AI-Marketplace`

### Prerequisites

Pull the official packs once:

```
nono pull nolabs-ai/claude
nono pull nolabs-ai/pi
nono pull nolabs-ai/opencode
```

Then symlink the local profiles into place:

```
./install.sh
```

## Git authentication

You keep your SSH remotes (`git@github.com:...`). Inside the sandbox, git
automatically rewrites them to HTTPS and authenticates with a PAT — so `~/.ssh`
stays blocked.

### How it works

The auth flow uses git's own `GIT_CONFIG_COUNT` / `GIT_CONFIG_KEY_N` / `GIT_CONFIG_VALUE_N`
environment variables — a git feature since v1.7.12 (2012). nono's only role is `set_vars`,
which puts them into the sandbox environment. Git does the rest.

**Step by step:**

1. **envoke** sets `GH_TOKEN` in your shell.
2. **nono** starts the sandbox — `allow_vars` lets `GH_TOKEN` through, `set_vars` injects
   `GIT_CONFIG_*` variables.
3. **Git** reads `GIT_CONFIG_*` and treats them as in-memory `.gitconfig` entries:
   - `url.*.insteadOf` rewrites `git@github.com:` to `https://github.com/`
   - `credential.*.helper` provides a command to fetch the token
4. **`git push`** triggers the credential helper (`gh`, `printf`), which reads the
   token from the environment and returns it to git.
5. **Git authenticates** with the token — no SSH keys, no files on disk.

| Host | Token var | Helper |
|---|---|---|
| GitHub | `GH_TOKEN` | `gh auth git-credential` |
| GitLab | `GL_TOKEN` | basic auth via printf |
| Codeberg | `CB_TOKEN` | basic auth via printf |

If GitLab or Codeberg push auth breaks, swap to their native CLIs — same pattern as
GitHub: `!glab auth git-credential` or `!tea auth git-credential`.

### Usage

1. Install [envoke](https://github.com/OpalBolt/envoke) and configure your PATs.
2. Run `envoke resolve` before launching a session.
3. Start your agent — `nono run --profile pi -- pi`.

Git push/pull uses the PAT automatically. SSH remotes are untouched outside the sandbox.

Fine-grained PATs need `Contents: Read and write` and must be authorized for the target repo.

## Filesystem grants (git-auth)

- `~/.local/share/rtk/` — read+write (app data)
- `~/.config/gh` — read (GitHub CLI config)
- `~/.cache/nix` — read (nix eval cache)

Everything else (workdir, /tmp, agent config dirs) comes from the official pack
profiles. `~/.ssh` is blocked by the `deny_credentials` group — SSH keys never
enter the sandbox.

## Adding a new host

Add rows to `git-auth.json` `set_vars`, increment `GIT_CONFIG_COUNT`, and add the token to `allow_vars`. For self-hosted instances, swap the domain.
