# Grouped Services

**Works with: OSS** (open source Kargo and the Akuity Platform)

Promotes several services together, as one unit:

```
productpage image (frontend) ┐
                             ├→ test → uat → prod
details image (backend)      ┘
```

Use it when services depend on each other and must change together. If they can
be released on their own, give each one its own Warehouse instead.

The example runs two services from Istio's
[Bookinfo](https://istio.io/latest/docs/examples/bookinfo/) app. Istio itself is
not needed.

Kargo docs: [Grouped Services](https://docs.kargo.io/user-guide/patterns#grouped-services)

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
sed "s|<gitops-repo>|$GITOPS_REPO|" patterns/grouped-services/*.yaml |
  kubectl --context kind-kargo-cookbook apply -f -
```

**4. Watch `test` and `uat`.** Open
<http://localhost:31081/project/grouped-services> (password `admin`). Freight appears
within a minute or two and moves through `test` and `uat` by itself.

**5. Promote to `prod`.** Drag the Freight onto `prod` and confirm.

## Expected result

All three Stages are healthy and hold the same Freight:

![The grouped-services pipeline in Kargo, with both services at 1.20.3 in test, uat and prod](pipeline.png)

Your versions may be newer.

The Freight lists two images with the same version. The Warehouse waits for that:
if only one image has a new version, it creates no Freight
(`freightCreationCriteria` in [`kargo.yaml`](kargo.yaml)).

To see the app in `prod`, run this and open
<http://localhost:9080/productpage>:

```shell
kubectl --context kind-kargo-cookbook port-forward -n grouped-services-prod svc/productpage 9080
```

The page shows book details from the backend. It also says that reviews are
unavailable, because this example leaves that service out.

Your fork also has three new branches, `stage/grouped-services/test`, `uat` and
`prod`. Each holds exactly what is deployed to that Stage.

## How it works

| File | What it does |
|---|---|
| [`kargo.yaml`](kargo.yaml) | The pipeline: one Warehouse that watches both images, and three Stages |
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
kubectl --context kind-kargo-cookbook delete applicationset grouped-services -n argocd
kubectl --context kind-kargo-cookbook delete project.kargo.akuity.io grouped-services
kubectl --context kind-kargo-cookbook delete namespace grouped-services-test grouped-services-uat grouped-services-prod
git push origin --delete stage/grouped-services/test stage/grouped-services/uat stage/grouped-services/prod
```

Or remove everything: `kind delete cluster --name kargo-cookbook`. Then delete
your fork and the token on GitHub.
