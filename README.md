# Kargo Quickstart Template

These are the supporting files for [the Kargo Quickstart tutorial](#) in the Akuity docs.

This tutorial will walk you through a working example using Kargo with the Akuity Platform, to manage the promotion of an image from stage to stage in a declarative way.

Ultimately, you will have a Kubernetes cluster, with Applications deployed using an Argo CD control plane; and handle promotion with Kargo.

## Pipeline patterns

Runnable examples of two [Kargo pipeline patterns](https://docs.kargo.io/user-guide/patterns).
They are separate from the tutorial above and run on a local cluster with open
source Kargo.

| Example | What it shows |
|---|---|
| [Image Updater](patterns/image-updater) | Roll out new versions of one image, Stage by Stage |
| [Grouped Services](patterns/grouped-services) | Promote several services together, as one unit |