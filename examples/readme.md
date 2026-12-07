# Setting up secrets and variables

The workflows read their passwords and keys from GitHub secrets, and their plain settings from GitHub
variables. Values shared by many projects live on the organization; project-specific ones on the repository.

- **Organization:** Settings → Secrets and variables → Actions → *New organization secret* (or the
  *Variables* tab). Choose which repositories can use it.
- **Repository:** the repository's Settings → Secrets and variables → Actions → *New repository secret*.

The project's workflow file passes each secret to the shared workflow under the name the shared workflow expects,
for example `KUBE_CONFIG: ${{ secrets.KUBE_CONFIG_MIT }}`. The files in this folder show it for each workflow;
copy one into the project's `.github/workflows/` folder and adjust the values.

## Docker and Kubernetes (backend and frontend pipelines)

| Name | Kind | Value |
|---|---|---|
| `DOCKERHUB_USERNAME` | organization variable | The Docker Hub account. Images are pushed as `<DOCKERHUB_USERNAME>/<image-name>`. |
| `DOCKERHUB_TOKEN` | organization secret | Docker Hub → Account settings → Personal access tokens, with *Read & Write*. |
| `KUBE_CONFIG_MIT` | organization secret | The cluster's kubeconfig, base64-encoded (below). |
| `FRONTEND_BUILD_SECRETS` | repository secret | The frontend's `.env` content. Public values only: they end up in the browser bundle. |
| `SSH_PRIVATE_KEY` (any name) | repository secret | Only for private git dependencies: a read-only deploy key of the dependency's repository. |

Encode a kubeconfig on macOS (Linux: `base64 -w0 kubeconfig.yaml`):

```bash
base64 -i kubeconfig.yaml | pbcopy
```

## Website deploy over FTP

| Name | Kind | Value |
|---|---|---|
| `WEB_DEPLOY_SERVER` | organization variable | The host's FTP address, e.g. `ftp.example.com`. |
| `WEB_DEPLOY_USERNAME` | organization variable | The FTP user. |
| `WEB_DEPLOY_PASSWORD` | organization secret | Its password. |

Server and user name are variables, not secrets: a project can only pass variables as the shared
workflow's inputs. One FTP user serves several sites, each in its own folder; every site's workflow
sets its folder in `server-dir`. Share the three with the website repositories only.

## Policy upload

`POLICY_FTP_PASS` (organization secret): the password of the `policy-pipeline` FTP user.

## Google Play

| Name | Kind | Value |
|---|---|---|
| `GOOGLE_PLAY_JSON` | organization secret | The service account's JSON key: the whole file (below). |
| `GOOGLE_KEYSTORE_BASE64` | repository secret | The upload keystore (`.jks`), base64-encoded. |
| `GOOGLE_KEY_PROPERTIES_BASE64` | repository secret | `keystore.properties`, base64-encoded. |
| `FRONTEND_BUILD_SECRETS` | repository secret | Optional: the app's `.env` content. |

```bash
base64 -i upload-keystore.jks | pbcopy
base64 -i android/keystore.properties | pbcopy
```

### Getting the service account JSON

1. In the [Google Play Console](https://play.google.com/console), open **Setup → API access**.
2. Click **Create new service account**; it opens the Google Cloud Console.
3. Create the service account and download a JSON key for it.
4. Back in the Play Console, grant the account access to the app with the release permissions
   ("Release to production, exclude devices, and use Play App Signing", or only testing tracks).

The file looks like this; store all of it as the secret:

```json
{
    "type": "service_account",
    "project_id": "your-project-id",
    "private_key_id": "xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx",
    "private_key": "-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n",
    "client_email": "your-service-account@your-project-id.iam.gserviceaccount.com",
    "client_id": "123456789012345678901",
    "auth_uri": "https://accounts.google.com/o/oauth2/auth",
    "token_uri": "https://oauth2.googleapis.com/token",
    "auth_provider_x509_cert_url": "https://www.googleapis.com/oauth2/v1/certs",
    "client_x509_cert_url": "https://www.googleapis.com/robot/v1/metadata/x509/your-service-account%40your-project-id.iam.gserviceaccount.com"
}
```

The first upload of a new app must be done by hand in the Play Console; after that the workflow can upload.
While the app itself is still a draft, set `release-status: 'draft'`.
