# Contributing

Thanks for helping. Please open an issue before a large change.

1. Set up the project as described in the [README](README.md).
2. Read [FOLDER_STRUCTURE.md](FOLDER_STRUCTURE.md) for the layering rules and
   [RULES.md](RULES.md) for the coding rules.
3. Branch from `main`. Use [Conventional Commits](https://www.conventionalcommits.org),
   for example `feat(care): add fuel fill export`.
4. Before pushing, run `rps check` (format, analyze, test), or the same commands from
   [`rps.yaml`](rps.yaml) if you do not use `rps`.
5. Add a line to [CHANGELOG.md](CHANGELOG.md) for user-visible changes.
6. Open a pull request and fill in the template. CI runs format, analyze, custom
   lint and tests. Do not change `version:` in `pubspec.yaml` in a normal PR: the
   maintainer bumps it when publishing a release (see [docs/CI_CD.md](docs/CI_CD.md)).

Security problems: do not open an issue. Follow [SECURITY.md](SECURITY.md).

By contributing you agree that your work is released under the [MIT license](LICENSE).
