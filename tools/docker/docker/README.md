# Docker

One rootless Docker daemon runs under the system user `docker-rootless`. It is
the default daemon, at `/run/docker.sock`. The host user and the sandboxed
agents use it with the usual `docker` commands. The root daemon is masked.

## Install

```zsh
./install
```

Run it as your own user, because it calls `sudo` itself. You can run it again at
any time. It restarts the daemon, so running containers stop.

It removes the host user from the `docker` group. An open session keeps the
group until you log out.

## How it works

| File                                      | Runs as                                       | Role                                                         |
| ----------------------------------------- | --------------------------------------------- | ------------------------------------------------------------ |
| `config/rootless/docker-rootless.service` | systemd                                       | Starts `daemon` at boot                                      |
| `config/rootless/daemon`                  | root                                          | Hides the personal folders, mounts the shared folders        |
| `config/rootless/dockerd`                 | `docker-rootless`, root of its user namespace | Runs `bindfs` on each shared folder, then the real `dockerd` |

The installer copies these files to root-owned folders. With a link into
`~/.oroshi`, an agent could change code that root runs. After a change in
`config/rootless/`, run `./install` again.

`daemon` works in a private mount namespace, where `/home`, `/tmp`, `/run/user`,
`/media` and `/mnt` are empty. A container that mounts `$HOME` or `/` sees only
the shared folders there.

Each shared folder goes through two layers:

1. An idmapped mount turns the host user into `docker-rootless`, and the
   reverse. Every file belongs to the host user on disk.
2. `bindfs`, above it, lets every container user read and write. Without it,
   only the root user of a container could write.

The daemon refuses to start when a shared folder is missing, leads somewhere
else, or is not mapped. An agent could otherwise replace a shared folder by a
link to `~/.ssh`.

## Shared folders

Containers can mount only these folders, at the same path as on the host:

- `$OROSHI_FOLDER_DEV`
- `$OROSHI_FOLDER_WORKTREES`
- `$OROSHI_ROOT_MAIN`
- `$OROSHI_FOLDER_CACHE/bats`

Docker refuses any other folder of `$HOME` with "permission denied". For another
path in `/tmp`, the container gets an empty folder.

To add a folder:

1. Add it to `SHARED_FOLDERS` in `install`.
2. Run `./install` again.

The folder must exist, belong to the host user, and contain no link in its path.

## Known limits

- A container gets no event when the host changes a file, so file watchers do
  not work.
- Memory and CPU limits are not available, because `docker-rootless` has no
  systemd session.
- A container cannot publish a port below 1024.
- PostgreSQL data in a shared folder is not tested. It requires strict
  permissions.
- Docker 28 cannot pull images in the old format, such as `php:5.3-apache`.
- Agents can see, enter and delete all containers.

## Debug

```zsh
systemctl status docker-rootless
journalctl --unit docker-rootless
```

After three failed starts in one minute, systemd stops trying. Fix the cause,
then run `./install` again.

## Return to the root daemon

The installer does not delete the data of the root daemon, in `/var/lib/docker`.

```zsh
sudo systemctl disable --now docker-rootless
sudo rm /run/docker.sock
sudo systemctl unmask containerd.service docker.service docker.socket
sudo systemctl enable --now containerd.service docker.socket docker.service
sudo usermod --append --groups docker "$USER"
```

Then log out and log in again. With this group, any program of the host user has
root access to the host.
