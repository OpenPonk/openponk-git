# OpenPonk: Git

[![Nightly](https://github.com/OpenPonk/openponk-git/actions/workflows/nightly.yml/badge.svg)](https://github.com/OpenPonk/openponk-git/actions/workflows/nightly.yml) [![Coverage Status](https://coveralls.io/repos/github/OpenPonk/openponk-git/badge.svg?branch=master)](https://coveralls.io/github/OpenPonk/openponk-git?branch=master)

Git integration extension for uploading and downloading diagrams and models to/from GitHub and GitLab repositories directly from the [OpenPonk](https://openponk.org) workbench. Included in [`class-editor`](https://github.com/OpenPonk/class-editor) (`complete`) and all-in-one builds.

## Installation

See [openponk.org/#direct-installation](https://openponk.org/#direct-installation) for the supported Pharo version.

```smalltalk
Metacello new
	baseline: 'OpenPonkGit';
	repository: 'github://OpenPonk/openponk-git';
	load.
```

## Documentation

Part of the [OpenPonk](https://openponk.org) platform. For architecture, the repository catalog, and contributing guidelines, see [`OpenPonk/.github`](https://github.com/OpenPonk/.github/blob/main/profile/README.md).
