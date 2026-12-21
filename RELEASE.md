# Release

This information is only useful for maintainers of this library, not for its
users.

To **release** a new version of this library:

  1. Make your changes (duh!).

  1. Update the version in [`mix.exs`](./mix.exs) and update the
     [changelog](./CHANGELOG.md) file.

  1. Commit and push to `main`.

  1. Release a *new tag*. The tag must be `v` followed by the version in
     `mix.exs`:

     ```shell
     git tag -a vx.x.x -m "Release vx.x.x"
     ```

  1. Push the tag to GitHub: `git push --tags`.

CI does the rest. The [release workflow](./.github/workflows/release.yml):

  1. Builds all NIFs and uploads them to the GitHub release of the tag.

  1. Generates the checksum file from the uploaded NIFs.

  1. Publishes the package and its docs to Hex with
     [`hexpm/release-action`](https://github.com/hexpm/release-action).

If a job fails, fix the cause and re-run the failed jobs. The publish job does
nothing if the version is already on Hex.

## Setup

The publish job authenticates with [Workload
Identity](https://hex.pm/docs/workload-identity), so the repository stores no
Hex key. It needs:

  * A GitHub environment named `release` that allows the tag pattern `v*`.

  * A workload identity on the Hex package, with repository owner
    `whatyouhide`, repository `nimble_lz4`, workflow `release.yml`, and
    environment `release`.
