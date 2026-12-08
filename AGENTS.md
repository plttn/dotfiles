# Working in this repo

This is a chezmoi source directory for public dotfiles. Read README.md for the
layout. These rules cover what isn't obvious from the files.

## The repo is public

- Internal names (work hosts, org names, vault and item names, work emails,
  internal tool names) only go in encrypted files. That includes comments and
  commit messages.
- `.githooks/pre-push` runs betterleaks on the commits being pushed (patches
  and messages) and blocks secrets and internal names. Its rules live in the
  encrypted `private_dot_config/private_betterleaks/encrypted_private_dotfiles.toml.age`,
  deployed to `~/.config/betterleaks/dotfiles.toml`. Add new internal terms
  there, never to a plain-text file. Don't bypass it with `--no-verify`
  unless the user confirms a finding is a false positive.
- The hook only sees what's pushed. Before committing, still check new
  unencrypted files by eye.

- Public keys are fine to commit. Private keys never are.

## SSH and GitHub

- On work machines, keys are routed by remote URL, not by folder. The
  encrypted `~/.ssh/config.d/work` defines SSH `Host` aliases (`github.com`
  uses the personal key), and the encrypted `~/.config/git/work.conf` sends
  org remotes to an alias with `url.<alias>.insteadOf`. Don't reintroduce
  folder-based `Match exec` rules.
- Every org that private Go modules (or any other non-interactive fetch)
  clone from needs a rewrite covering the `https://`, `git@github.com:` and
  `ssh://` forms. `go get` runs in the module cache, outside any repo, so the
  rewrite is the only thing that picks its key. GitHub orgs without a rewrite
  use the personal key.
- Leave the `hasconfig:remote.*.url` includes alone. They set commit identity
  and match the stored URL, which `insteadOf` doesn't change.
- The dotfiles remote uses SSH. Don't switch it to HTTPS: `gh` supplies the
  token there, and its active account is the work one.
- Check an alias with `ssh -T git@<alias>`, and a repo's routing with
  `git remote -v` (which shows the rewritten URL).

## chezmoi gotchas

- chezmoi auto-commit is enabled: `chezmoi add`, `re-add`, `forget`, etc.
  commit immediately, with the target path as the message. Check the path is
  safe for a public repo before running them. Direct edits to the source
  directory still need a manual commit.
- chezmoi prompts before overwriting a file that changed since its last write.
  The prompt needs a TTY and fails here. Diff the file, keep anything the user
  added (copy it into the source first), and only then use `--force`.
- Files in the repo root (README.md, AGENTS.md, CLAUDE.md, the Brewfiles)
  must stay in `.chezmoiignore`, or chezmoi deploys them to `~`.
- Work-only targets belong in the `else` branch of `.chezmoiignore`.
- `chezmoi edit` opens an interactive editor and won't work here. For
  encrypted files: `chezmoi decrypt < file.age > tmp`, edit, then
  `chezmoi encrypt < tmp > file.age`. Keep the `.tmpl.age` suffix for
  encrypted templates.
- Templates use `missingkey=error`; a new data key needs a value on every
  machine (`""` or `false` when it doesn't apply).

## Testing changes

- Run `sh tests/check.sh`. It needs chezmoi, Python 3, Fish, and ShellCheck.
  It uses scratch homes and stubs, with no network or live 1Password calls.
- Render templates for both machine types with scratch configs instead of the
  real one: write a config with `is_work = true` and one with `false`, then
  `chezmoi --config <scratch> execute-template < file.tmpl` or
  `chezmoi --config <scratch> cat ~/target`.
- `chezmoi --config <scratch> managed` shows which targets a machine type gets.
- `brew-drift` needs fzf and a TTY. Test it with `fish --no-config` (so the
  user's fish config doesn't reorder `PATH`) and a stand-in `fzf` script that
  prints scripted selections.

## 1Password

- Each `op` call costs the user a biometric approval. Never run `op` to
  explore. Templates that call `onepasswordRead` cost one approval per
  `chezmoi diff`/`status`/`apply` on machines that render them. Give such
  templates a `create_` prefix when the file only needs writing once: chezmoi
  then skips rendering while the target exists.
- Run `sh "$(chezmoi source-path)/bootstrap-age-key.sh"` before the first
  `chezmoi diff`. Apply runs it again when the helper changes. The helper calls
  `op read` only when the key file is missing or empty.

## Homebrew

- `brew bundle dump` prints the installed set in Brewfile form, with options
  such as `trusted: true` and custom tap URLs. Copy entries from it rather
  than writing them by hand or with `brew bundle add`, which drops options.
- `brew bundle remove --formula` fails for formulae that no longer exist, and
  without `--formula` it leaves the description comment behind.
  `brew-drift` edits the text directly for that reason.
