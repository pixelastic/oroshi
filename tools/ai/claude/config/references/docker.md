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
