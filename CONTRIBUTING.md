# Contributing to PetMouse

Use [Issues](https://github.com/tobiccino/petmouse/issues) for reports and proposals. English and Vietnamese are both welcome.

- Start with the [build instructions](README.md#build-from-source). Make changes in `electron/app/` for shared UI, art, animation and audio; keep platform-specific work in the bridges. Keep existing pet IDs stable for saved presets.
- Run `npm test` from `electron/`. On Mac, also run `swift test` from the project root. Use `node_modules/.bin/electron app --preview-only` from `electron/` to exercise the UI with a temporary profile, without taking over the pointer.
- Explain what changed and which OS you tested. Include screenshots for visible changes, with personal information removed. Do not add application binaries or build folders.
- Contribute only work you can share under MIT. Include the source, license and required credits for third-party material. Never include signing keys, tokens or personal configuration.

## Releases for maintainers

Pushes to `main` and manual workflow runs produce test archives in GitHub Actions without publishing a Release. Test both archives on their target systems before tagging.

Keep the version in `electron/app/package.json`, `electron/package.json`, its lockfile and `electron/bridge/Input.csproj` in sync. Update [the changelog](CHANGELOG.md). A pushed version tag matching the app version (for example `v3.0.0`) triggers publication of both ZIPs and SHA256SUMS. The workflow uses GitHub's built-in token and does not sign with a publisher certificate.
