---
# Demo entry — kept only to test the submission pipeline end-to-end.
# MUST BE REMOVED BEFORE PUBLIC LAUNCH (see submissions/README.md).
name: fzf
github: https://github.com/junegunn/fzf
category: cli-tool
tags: [cli, fuzzy-finder, search, terminal, go]
author: junegunn
release:
  android: n
  windows: y
  mac: y
  ios: n
  linux: y
  linux_formats: [tar.gz]
---

## Notes

**fzf** is a general-purpose command-line fuzzy finder.

It runs as a standalone process and plugs into any list-producing command
(`find`, `git`, `rg`, `ls`, …) over standard input/output, which makes it a
building block for fuzzy completion of history, files, processes and more.

Cross-platform binaries (Linux, macOS, Windows) are published as **GitHub
Release** assets — those are what the store's Install buttons use.
