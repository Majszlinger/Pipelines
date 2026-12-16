# Pipelines

Shared GitHub Actions workflows for our projects. A project calls one from a short file in its own
`.github/workflows/` folder; [examples/](examples/) has a ready file for each workflow, and
[examples/readme.md](examples/readme.md) explains how to set up the secrets they need.

```yaml
jobs:
    backend-pipeline:
        uses: Majszlinger/Pipelines/.github/workflows/docker-backend-pipeline.yml@main
```

Projects call these workflows with `@main`, so whatever is merged here applies to every project at
its next run. Keep changes backwards compatible (see [Maintaining this repository](#maintaining-this-repository)).

## Workflows

| Workflow | What it does | Example |
|---|---|---|
| [docker-backend-pipeline.yml](.github/workflows/docker-backend-pipeline.yml) | Python lint and tests on every run. On a release: build, push and scan the image, deploy it to Kubernetes. | [example](examples/docker-backend-pipeline.yml) |
| [docker-frontend-pipeline.yml](.github/workflows/docker-frontend-pipeline.yml) | Any Dockerized frontend (React, Vite, Flutter web): build the image with a `.env`. On a release: push, scan, deploy. | [example](examples/docker-frontend-pipeline.yml) |
| [web-ftp-deploy.yml](.github/workflows/web-ftp-deploy.yml) | Build a static website and sync it to a web host over FTPS or FTP. | [example](examples/web-ftp-deploy.yml) |
| [google-play-publish.yml](.github/workflows/google-play-publish.yml) | Build a signed Flutter app bundle and upload it to a Google Play track. | [example](examples/google-play-publish.yml) |
| [policy-publish.yml](.github/workflows/policy-publish.yml) | Upload the project's `policy/` folder to the shared policy server. | [example](examples/policy-publish.yml) |

Building blocks, used by the pipelines above and callable on their own:

| Workflow | What it does | Example |
|---|---|---|
| [docker-build-push.yml](.github/workflows/docker-build-push.yml) | Build, push and scan one image. | [example](examples/docker-build-push.yml) |
| [kube-deploy.yml](.github/workflows/kube-deploy.yml) | Point a Deployment at an image and wait until the new pods are ready. | [rollback example](examples/kube-deploy.yml) |
| [py-backend-test.yml](.github/workflows/py-backend-test.yml) | `py-unit-test.yml`, then `py-integration-test.yml`. | [example](examples/py-backend-test.yml) |
| [py-unit-test.yml](.github/workflows/py-unit-test.yml) | flake8 and pytest (with a MongoDB 8 service; pulled logged in to Docker Hub when `DOCKERHUB_TOKEN` is passed). | |
| [py-integration-test.yml](.github/workflows/py-integration-test.yml) | pytest on `tests/integration` (with a MongoDB 8 service, same login as above). | |

[docker-frontend-react-pipeline.yml](.github/workflows/docker-frontend-react-pipeline.yml) is the old name of
`docker-frontend-pipeline.yml` and only forwards to it. To switch, change `docker-frontend-react-pipeline.yml`
to `docker-frontend-pipeline.yml` in the project's `uses:` line; nothing else changes.

## Docker pipelines: what runs when

| Event in the project | Backend pipeline | Frontend pipeline |
|---|---|---|
| Push, pull request | lint and tests | build the image (a push also pushes it as `<branch>-<sha>`); no deploy |
| Release published | tests, then build, push, scan, deploy | build, push, scan, deploy |

- **Tags.** Release `v1.4.2` is pushed as `<owner>/<image-name>:v1.4.2` and `:latest`, and that tag is deployed.
  The owner is the `DOCKERHUB_USERNAME` variable, or the `image-namespace` input.
- **Vulnerability scan.** After the push, Trivy scans the image for known vulnerabilities that already have a fix
  (severity HIGH and CRITICAL) and writes the report to the run's summary page. It only reports; with
  `fail-on-vulnerabilities: true` a finding stops the deploy instead.
- **Deploy check.** The deploy waits up to 10 minutes for the new pods to become ready and fails the run if they
  don't. The previous pods keep serving in that case; nothing goes down.
- **`.env`.** Frontends: `ENV_FILE_CONTENT` is written to `<base-dir>/.env` before the build. Everything in it ends
  up in the JavaScript that browsers download, so it holds public settings only (API URLs, client IDs), never
  passwords or keys. Backends: no `.env` is written; runtime settings come from Kubernetes.
- **Build cache.** Docker layers are cached between runs, so a rebuild with unchanged dependencies is faster.

## Website deploy (FTP)

`web-ftp-deploy.yml` runs `npm ci`, `npm run build` (and an optional `test-command`) and syncs `source-dir`
(default `dist`) into `server-dir` on the host. For a site without a build step, set `build-command: ''`
and `source-dir: '.'`.

- **Only changes are uploaded.** The action keeps a list of what it uploaded in `.ftp-deploy-sync-state.json`
  inside `server-dir`. Files removed from the build are deleted from the server; files it never uploaded
  (user uploads, other sites) are left alone. The first run uploads everything.
- **Hide the state file** from visitors on Apache/LiteSpeed hosts, in the site's `.htaccess`:
  ```apache
  <Files ".ftp-deploy-sync-state.json">
    Require all denied
  </Files>
  ```
- **FTPS is the default** (the password is encrypted). If the host has no FTPS, set `protocol: ftp`.
- **First setup:** run it with `dry-run: true`; the log lists what would be uploaded and deleted.
- `site-url` makes the run check that the site answers after the upload.

## Settings the projects need

| Name | Kind | Set on | Used by |
|---|---|---|---|
| `DOCKERHUB_USERNAME` | variable | organization | Docker pipelines: login, and owner of the images |
| `DOCKERHUB_TOKEN` | secret | organization | Docker pipelines; optional for `py-*-test.yml`, where it logs the MongoDB pull in (without it the pull is anonymous and can hit Docker Hub's 429 limit) |
| `KUBE_CONFIG_MIT` → `KUBE_CONFIG` | secret | organization | deploys (a base64-encoded kubeconfig) |
| `FRONTEND_BUILD_SECRETS` → `ENV_FILE_CONTENT` | secret | repository | frontend `.env` (public values) |
| `SSH_PRIVATE_KEY` | secret | repository | backends with private git dependencies |
| `WEB_DEPLOY_SERVER`, `WEB_DEPLOY_USERNAME` | variables | organization | website deploy |
| `WEB_DEPLOY_PASSWORD` → `FTP_PASSWORD` | secret | organization | website deploy |
| `POLICY_FTP_PASS` | secret | organization | policy upload |
| `GOOGLE_PLAY_JSON` | secret | organization | Google Play |
| `GOOGLE_KEYSTORE_BASE64`, `GOOGLE_KEY_PROPERTIES_BASE64` | secrets | repository | Google Play |

`A → B` means the project stores the secret as `A` and passes it to the workflow as `B` (see the examples).
How to create each one: [examples/readme.md](examples/readme.md).

## Other files

- [ios/ci_scripts/](ios/ci_scripts/) and [android/ci_scripts/](android/ci_scripts/): templates for Flutter apps built
  in Xcode Cloud. Copy them into the app's `ios/ci_scripts/`. They install Flutter (`FLUTTER_VERSION`, default
  3.22.3) and build `.env` from `env.template` plus the environment variables set in Xcode Cloud.

## Maintaining this repository

- [lint-workflows.yml](.github/workflows/lint-workflows.yml) runs [actionlint](https://github.com/rhysd/actionlint)
  on every push and pull request. It checks syntax, expressions, the scripts (through shellcheck) and that every
  internal `uses:` passes inputs and secrets that exist.
- Dependabot opens one pull request a month that bumps the actions used here.
- Renaming or deleting a workflow breaks every project that calls it. Keep the old file as a forwarder (like
  `docker-frontend-react-pipeline.yml`) until the projects have switched.
- New inputs need a default, so existing callers keep working without changes.
