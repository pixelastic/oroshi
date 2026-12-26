# Docker helpers

Use these helpers instead of raw `docker` commands.

- `docker-alpine-version`: Returns the latest available version of a package in
  Alpine Linux
- `docker-comment-colorize`: Displays a colorized version of a commit message
- `docker-container-colorize`: Displays a colorized version of a container name
- `docker-container-count`: Count the number of containers of a specific image
- `docker-container-exists`: Checks if a container exists
- `docker-container-id`: Return the id of a container, from its name
- `docker-container-image-id`: Returns the id of the image used by a container
- `docker-container-image-name`: Returns the name of the image used by a
  container
- `docker-container-is-running`: Checks if a container is running
- `docker-container-list`: Display the list of all local containers
- `docker-container-name`: Return the name of a container, from its id
- `docker-container-remove`: Remove docker containes
- `docker-container-state`: Returns the state of a container
- `docker-container-stop`: Stop a running container
- `docker-date-colorize`: Displays a colorized version of a relative date
- `docker-hash-colorize`: Displays a colorized version of a hash
- `docker-image-build`: Build a new image from a Dockerfile
- `docker-image-colorize`: Displays a colorized version of an image name
- `docker-image-comment`: Outputs the comment (commit message) associated with
  an image
- `docker-image-copy`: Copy a Docker image onto a new name
- `docker-image-copy-github`: Copy a Docker image to follow the GitHub Registry
  naming
- `docker-image-count`: Count the number of images sharing the same name (but
  with different tags)
- `docker-image-description`: Display the description of an official Docker
  image
- `docker-image-exists`: Checks if a local image exists
- `docker-image-id`: Return the id of an image, from its name
- `docker-image-is-running`: Checks if a specified image is used by a running
  container
- `docker-image-list`: Display the list of all local images, ordered by name
  then reverse tag
- `docker-image-name`: Return the name and tag of an image, from its id
- `docker-image-pull`: Pull a docker image from Docker Hub
- `docker-image-push`: Push a docker image to GitHub
- `docker-image-remove`: Remove docker images
- `docker-images-remote-refresh`: Writes on disk a list of all official Docker
  images on Docker Hub
- `docker-oroshi-commit`: Commits a running oroshi container into an image
- `docker-oroshi-container`: Output the name of the container running the
  highest version of oroshi
- `docker-oroshi-list`: Display the list of all oroshi images
- `docker-oroshi-run`: Runs my oroshi image
- `docker-oroshi-tag`: Outputs the highest oroshi tag (excluding "latest")
- `docker-run`: Runs a specific image, as a wrapper around docker run
- `docker-run-interactive`: Runs a specific image interactively
- `docker-size-colorize`: Displays a colorized version of a filesize
- `docker-status-colorize`: Displays a colorized version of a status
- `docker-tag-color`: Returns the color of a given tag
- `docker-tag-colorize`: Displays a colorized version of a tag anme

If unsure about flags, run `<helper> --help`.

## The daemon

One rootless daemon serves you and the user, with no setup. No helper covers
`docker compose`, so run it directly. Only remove the containers and images that
you created.

- **Shared folders**: a container can only mount files from
  `$OROSHI_FOLDER_DEV`, `$OROSHI_FOLDER_WORKTREES`, `$OROSHI_ROOT_MAIN` and
  `$OROSHI_FOLDER_CACHE/bats`, at the same paths as on the host. Another folder
  of the home or of `/tmp` is empty or refused. Every container user can write
  there, and the files belong to the user on the host.
- **Ports**: publish a port from 1024 up, on localhost only:
  `--publish 127.0.0.1:8080:80`.
- **File events**: a container gets no event when a file changes on the host.
  File watching does not work, so restart the container or use polling.
