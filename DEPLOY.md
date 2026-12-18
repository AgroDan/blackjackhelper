# Blackjack Helper deployment

The server embeds Blackjack.html at build time. It serves the game at / on port 8080. Rebuild the image after changing the page. The game still works as a standalone HTML file.

## Run locally

Build in the project directory with Docker configured for Linux containers.

```sh
docker build -t blackjackhelper:1.0.0 .
```

Alternatively, load the supplied Linux AMD64 archive from its download directory.

```sh
docker load -i blackjackhelper-1.0.0-linux-amd64.tar
```

Start the container and open [the game](http://localhost:8080/). Stop it with Ctrl+C.

```sh
docker run --rm --read-only --cap-drop ALL -p 127.0.0.1:8080:8080 blackjackhelper:1.0.0
```

The local command only publishes to this computer. The image runs as UID and GID 65532. It needs no writable volume or database. Preferences live in the browser and session scores reset on reload.

## Publish privately with GitHub Actions

After review, include the workflow, Dockerfile, .dockerignore, server.go and Blackjack.html in the push to main. Changes to those files trigger **Publish private GHCR image**. For an on-demand build, open Actions, select that workflow, choose Run workflow and select main. Other branches and pull requests do not publish.

The workflow uses the repository GITHUB_TOKEN with contents read and packages write. No personal token or cluster credentials go in Actions. New GHCR packages default to private. If the package already exists, confirm its visibility is private and grant AgroDan/blackjackhelper write access under Package settings → Manage Actions access. The workflow stops if the API reports a non-private package or a lookup error other than 404.

The build checks the AMD64 container against Blackjack.html, then publishes Linux AMD64 and ARM64 under `ghcr.io/agrodan/blackjackhelper:sha-<full-commit-sha>`. After verifying the published image, the workflow also updates `ghcr.io/agrodan/blackjackhelper:latest` if the commit is still at the tip of main. It checks that both tags resolve to the same multi-platform index. Each successful run lists the exact multi-platform image digest in its summary. Use that digest for a repeatable rollout. A rebuild can change the digest even when the source commit is unchanged.

## Pull the private image into Kubernetes

1. Use an existing registry integration or create a Kubernetes image pull Secret named `ghcr-pull` in the target namespace. Use a GitHub account with read access to the package and a classic token limited to `read:packages`. Keep the token outside Git. See [GHCR authentication](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry) and [Kubernetes pull secrets](https://kubernetes.io/docs/tasks/configure-pod-container/pull-image-private-registry/).
2. In your deployment copy of kubernetes.yaml, replace the web container's image with the exact `ghcr.io/agrodan/blackjackhelper@sha256:…` reference from the run summary. If using the Secret, add these lines under `spec.template.spec`, alongside `containers`.

   ```yaml
   imagePullSecrets:
     - name: ghcr-pull
   ```

3. Confirm the cluster context and namespace, then use the apply and rollout commands below. Publishing an image never updates your cluster automatically. To roll back, apply the previous digest.

## Local clusters and manual publishing

For a local cluster, import the tagged image into the cluster's node image store first. For a remote cluster, tag and push to a registry your nodes can access. Replace registry.example.com/team with your registry and project.

```sh
docker tag blackjackhelper:1.0.0 registry.example.com/team/blackjackhelper:1.0.0
docker push registry.example.com/team/blackjackhelper:1.0.0
```

Set the image field in kubernetes.yaml to the same registry path and tag. Configure image pull credentials if needed. The supplied archive targets Linux AMD64. For ARM64 or mixed nodes, build and publish from the project instead.

```sh
docker buildx build --platform linux/amd64,linux/arm64 -t registry.example.com/team/blackjackhelper:1.0.0 --push .
```

Confirm the cluster context and namespace before applying the Deployment and internal ClusterIP Service.

```sh
kubectl config current-context
kubectl apply -f kubernetes.yaml
kubectl rollout status deployment/blackjackhelper
kubectl port-forward service/blackjackhelper 8080:80
```

Open [the forwarded service](http://localhost:8080/). For shared access, route the root of a dedicated hostname to service blackjackhelper on port 80 through your cluster's HTTPS gateway or ingress. Use a new image tag for each release and update the manifest.
