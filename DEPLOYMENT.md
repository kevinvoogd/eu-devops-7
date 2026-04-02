# LocalStack Deployment on Kubernetes

## Steps

### 1. Add the LocalStack Helm repo
```bash
helm repo add localstack https://localstack.github.io/helm-charts
helm repo update
```

---

### 2. Create a Kubernetes secret for the auth token

Instead of hardcoding the token in `values.yaml`, store it in a Kubernetes Secret so it is never exposed in plain text in version-controlled files.

```bash
kubectl create secret generic localstack-auth \
  --from-literal=token=<LOCALSTACK_AUTH_TOKEN> \
  --namespace eudevops7
```

---

### 3. Create `values.yaml`

The values file configures:
- The auth token read from the secret created above
- Eager initialization of specific AWS services
- A NodePort service so the pod is reachable from outside the cluster
- An Ingress rule so LocalStack is accessible via a hostname, routed through the nginx ingress controller

```yaml
extraEnvVars:
  - name: LOCALSTACK_AUTH_TOKEN
    valueFrom:
      secretKeyRef:
        name: localstack-auth
        key: token
  - name: SERVICES
    value: "s3,dynamodb,sqs,cloudwatch"

service:
  type: NodePort

ingress:
  enabled: true
  ingressClassName: nginx
  hosts:
    - host: midominio.local
      paths:
        - path: /
          pathType: Prefix
```

> **Note:** `ingressClassName: nginx` is required so the nginx ingress controller picks up the rule. Without it, the ingress is created but ignored (`Ingress Class: <none>`).

---

### 4. Install LocalStack into the `eudevops7` namespace

```bash
helm upgrade --install localstack localstack/localstack \
  --namespace eudevops7 \
  --create-namespace \
  --values values.yaml
```

---

### 5. Add local DNS resolution for `midominio.local`

Because `midominio.local` is not a real public domain, the machine needs to know to resolve it locally. This is done by adding an entry to `/etc/hosts`, which is the system's local DNS override file — checked before any external DNS lookup.

```bash
echo "127.0.0.1 midominio.local" | sudo tee -a /etc/hosts
```

After this, any request to `midominio.local` from this machine will resolve to `127.0.0.1` (localhost), where the nginx ingress controller is listening and will forward traffic to LocalStack inside the cluster.

Verify it was added:
```bash
cat /etc/hosts | grep midominio
```

---

### 6. Configure AWS CLI credentials

LocalStack does not validate real AWS credentials — it accepts any non-empty values. However, the AWS CLI requires credentials to be set before making any request, otherwise it refuses to run.

Setting dummy values satisfies the CLI's requirement without needing a real AWS account:

```bash
aws configure set aws_access_key_id test
aws configure set aws_secret_access_key test
aws configure set default.region eu-west-1
```

These values are stored in `~/.aws/credentials` and `~/.aws/config`.

---

### 7. Verify services are running

Health check:
```bash
curl -s http://midominio.local/_localstack/health | jq '.services | {s3, sqs, dynamodb, cloudwatch}'
```

List S3 buckets (triggers lazy initialization of S3):
```bash
aws --endpoint-url http://midominio.local s3 ls --region eu-west-1
```

> In LocalStack v3+, services initialize lazily on first use. The health check will show `null` for a service until it receives its first request, at which point it switches to `"running"`.
