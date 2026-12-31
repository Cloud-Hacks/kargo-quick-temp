# Image Updater

**Works with: OSS** (open source Kargo and the Akuity Platform)

Rolls out new versions of one container image, one Stage at a time:

```
nginx image → test → uat → prod
```

Use it when the image version is the only thing you want to promote. Changes to
the manifests on `main` are not promoted by themselves: they go out with the
next image.

Kargo docs: [Image Updater](https://docs.kargo.io/user-guide/patterns#image-updater)

## Prerequisites and versions

- Docker, [kind](https://kind.sigs.k8s.io), `kubectl`, `helm` and the
  [GitHub CLI](https://cli.github.com) (`gh`)
- A GitHub account

The setup script installs everything else:

| Component | Version |
|---|---|
| Kargo | 1.12.10 |
| Argo CD | 3.5.5 (chart 10.10.5) |
| cert-manager | 1.21.2 |
| Kubernetes (kind) | 1.32.2 |

## Steps

Already done steps 1 and 2 for another example? Set `GITOPS_REPO` and go to
step 3.

**1. Fork this repository.** Kargo writes to your fork.

```shell
gh repo fork Cloud-Hacks/kargo-quick-temp --clone
cd kargo-quick-temp
export GITOPS_REPO=https://github.com/<you>/kargo-quick-temp.git
```

**2. Create the cluster and connect it to your fork.**

```shell
./setup/kind.sh
./setup/git.sh
```

`git.sh` asks for a GitHub token. Create a
[fine-grained token](https://github.com/settings/personal-access-tokens/new)
for your fork only, with **Contents: Read and write**.

**3. Start the example.**

```shell
sed "s|<gitops-repo>|$GITOPS_REPO|" patterns/image-updater/*.yaml |
  kubectl --context kind-kargo-cookbook apply -f -
```

**4. Watch `test` and `uat`.** Open
<http://localhost:31081/project/image-updater> (password `admin`). Freight appears
within a minute or two and moves through `test` and `uat` by itself.

**5. Promote to `prod`.** Drag the Freight onto `prod` and confirm.

## Expected result

All three Stages are healthy and hold the same Freight:

![The image-updater pipeline in Kargo, with nginx 1.29.8 in test, uat and prod](pipeline.png)

Your versions may be newer.

See the version running in `prod`:

```shell
kubectl --context kind-kargo-cookbook get deployment nginx -n image-updater-prod -o wide
```

Your fork also has three new branches, `stage/image-updater/test`, `uat` and
`prod`. Each holds exactly what is deployed to that Stage.

## How it works

| File | What it does |
|---|---|
| [`kargo.yaml`](kargo.yaml) | The pipeline: a Warehouse that watches the image, and three Stages |
| [`argocd.yaml`](argocd.yaml) | One Argo CD Application per Stage |
| [`app/`](app) | The Kustomize app: a shared base and one overlay per Stage |

Every promotion runs the same steps: set the image versions from the Freight,
render the manifests, push them to the Stage's branch, and sync Argo CD.

The sync ends with a [smoke test](app/base/smoke-test.yaml). If it fails, the
promotion fails and the Freight can't reach the next Stage.

Argo CD shows an error for a Stage until its first promotion creates its
branch. That is expected.

## Cleanup

Remove this example:

```shell
kubectl --context kind-kargo-cookbook delete applicationset image-updater -n argocd
kubectl --context kind-kargo-cookbook delete project.kargo.akuity.io image-updater
kubectl --context kind-kargo-cookbook delete namespace image-updater-test image-updater-uat image-updater-prod
git push origin --delete stage/image-updater/test stage/image-updater/uat stage/image-updater/prod
```

Or remove everything: `kind delete cluster --name kargo-cookbook`. Then delete
your fork and the token on GitHub.
