# clankbox

A spare NUC that agents live on. One container image is the fixed
environment; the agent harness (Claude Code, Codex, whatever's next) is just
a binary you run inside it. Everything durable — image, worktree layout,
sessions, keys — is owned by the box and defined in this repo.

**The one design rule:** the harness is swappable, the environment is not.
Nothing in this repo may depend on a specific agent vendor.

## What's in here

```
setup.sh            one-shot host setup (idempotent, re-run anytime)
docker/Dockerfile   the agent image — dev tools, non-root user, NO harness baked in
docker/daemon.json  docker log rotation (goes to /etc/docker/daemon.json)
bin/box             helper: worktree → container → tmux session
secrets/            example.env template; real keys live in gitignored default.env
```

## Setup (once, ~1 hour)

1. **Install Ubuntu Server 24.04 LTS** on the NUC. Enable OpenSSH during
   install. While you're at the console, drop your hardware key's public key
   in `~/.ssh/authorized_keys` — this LAN sshd is the break-glass path if a
   Tailscale ACL typo ever locks you out of a headless box. Don't disable it.

2. **Clone and run setup:**

   ```sh
   git clone https://github.com/jakeshoemaker/clankbox && cd clankbox
   bash setup.sh
   ```

   Installs docker + tmux, sets docker log rotation, installs tailscale,
   links `box` onto your PATH. It prints the remaining manual steps:
   `tailscale up --ssh` (then tag the node `tag:server` in the admin console
   so its auth never expires), fill in `secrets/default.env`, re-login for
   the docker group.

3. **Build the image:**

   ```sh
   box build
   ```

## Daily use

One worktree = one box = one tmux session, named `<project>-<branch>`:

```sh
box up ~/work/myproj/fix-auth        # start container + attach tmux
```

Inside, your worktree is at `/work`. First time only, install whatever
harness you want — installs go to a shared volume, so every future box
already has them:

```sh
npm i -g @anthropic-ai/claude-code   # or codex, or the next thing
claude
```

Detach with `ctrl-b d`; the agent keeps running. From your laptop:
`ssh nuc` (over Tailscale) then `box up ...` reattaches to the same session.

```sh
box ls                # what's running
box kill myproj-fix-auth
```

Adding a new harness = one `npm i -g` (or curl) inside a box, plus maybe a
key line in `secrets/default.env`. No new infrastructure.

## Safety rules (cheap now, expensive to learn later)

- **Never bind-mount `/var/run/docker.sock` into an agent container.**
  That's root on the host handed to a process that reads untrusted text.
  If an agent needs Docker someday, give it a DinD sidecar.
- **Never attach a self-hosted GitHub Actions runner to a public repo.**
  Fork + PR = arbitrary code execution on the box, inside your tailnet.
- **Keep the break-glass sshd** (step 1). Tailscale SSH is the front door,
  not the only door.
- Keys in `secrets/default.env` reach **every running box**. Use a
  fine-grained GitHub PAT scoped to the repos agents actually touch, not a
  classic token with `repo` on everything.

## Deferred on purpose (build when it hurts, not before)

- **Task intake** (issues → queue → agent picks up work): manual `box up` +
  typing the prompt is fine until it isn't. You'll learn the right shape of
  the queue by not having one first.
- **Monitoring stack** (Dozzle/Beszel/Uptime Kuma): `docker logs` and
  `htop` until something is actually mysterious.
- **Egress firewall per box**: worth doing once agents chew on untrusted
  issue bodies/PR diffs. Anthropic's `init-firewall.sh` pattern
  (anthropics/claude-code `.devcontainer`) is the reference when the time
  comes.
- **restic backups**: this repo *is* the backup for config. Add restic when
  the box accumulates state that isn't in git.
- **Framework laptop as burst capacity**: a Docker context over Tailscale,
  ~10 minutes whenever it's actually needed. Never a k3s node.
- **k3s, Ansible, Coder, NixOS, ZFS, Grafana, Headroom**: no. See the rule
  at the top — most of these are complexity that doesn't buy agent-agnosticism,
  and Headroom's own changelog documents a cost-inflation bug under Claude Code.

## Tested / untested

Honest status: **nothing here has run on the real NUC yet.** The scripts are
syntax-checked and `bin/box`'s logic (session naming, secrets guard, usage)
was exercised in a clean Linux sandbox — but that sandbox blocks registry
pulls, so the **image build itself is untested**, as are `setup.sh` and the
Tailscale steps. Written for stock Ubuntu Server 24.04; expect to nudge
something on the first `box build`.
