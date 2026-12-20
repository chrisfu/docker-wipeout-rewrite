# wipEout Rewrite... in Docker

This is a Docker packaged version of the [PhobosLab](https://github.com/phoboslab/wipeout-rewrite) re-implementation of the the 1995 PSX game wipEout.

What you find here will enable you to self-host what you can find at https://phoboslab.org/wipegame/ within Docker.

## Building the Docker image

The provided Dockerfile is multi-stage:

1. The build stage is based upon `debian:bookworm` and stashes all output WASM material, oven-ready within `/output`.
2. The final stage is based upon the official Nginx releases (specifically `nginx:mainline-alpine-slim`) and does little to modify that images original behavior. `/output` is copied to `/usr/share/nginx/html`, and we're done!

To build, simply run:

```sh
# Simple single-platform build
docker build -t docker-wipeout-rewrite:latest .
# ...or for a multi-platform build
docker buildx build --platform=linux/amd64,linux/arm64 -t docker-wipeout-rewrite:latest .
```

## Running the Docker image

```sh
# Run a new container called "wipeout" based on the image we just built
docker run -d -p 8080:80 --name wipeout docker-wipeout-rewrite:latest
# Visit http://localhost:8080 and give it a spin
# Stop and delete the container when you're finished with it
docker stop wipeout && docker rm wipeout
```

## How images are built

Images build themselves via GitHub Actions ([push-image.yml](.github/workflows/push-image.yml)), so you shouldn't need to lift a finger:

* Every hour, the workflow checks upstream [`master`](https://github.com/phoboslab/wipeout-rewrite/commits/master) for a new commit, and builds and pushes an image if there's one we haven't built yet. Pushes to `main` here do the same.
* Images are tagged `<upstream-sha8>-<builder-sha8>` (e.g. `b425ecb3-abc1c406`): the first half is the upstream commit, the second is the commit of this repo that built it. A change to either gets a brand new tag. `latest` always points at the newest build.
* Each new image automatically bumps the [Helm chart](https://github.com/chrisfu/charts/tree/main/charts/wipeout-rewrite) (`appVersion` set to the new tag, patch bump to `version`), which then gets released to https://chrisfu.github.io/charts.
* Want to rebuild anyway? Run the workflow manually (Actions → *Build wipEout image and release chart* → *Run workflow*) and tick `force` to rebuild and re-release even if the tag already exists.

To build a specific upstream commit locally, pass it as a build arg:

```sh
docker build --build-arg UPSTREAM_SHA=<commit> -t docker-wipeout-rewrite:latest .
```

## TODO

* ~~Add a Kubernetes Helm Chart~~ **DONE** Please see [here](https://artifacthub.io/packages/helm/chrisfu/wipeout-rewrite). 

# License

None. This is continuing in the spirit of [PhobosLab](https://github.com/phoboslab/wipeout-rewrite)'s stance on not slapping a license on what once was a copyrighted product. Please see https://github.com/phoboslab/wipeout-rewrite/blob/master/README.md for more.