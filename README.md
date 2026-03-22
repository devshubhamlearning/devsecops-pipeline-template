# devsecops-pipeline-template

A production-grade DevSecOps CI/CD pipeline template with security gates baked in at every stage. Available in both **CircleCI** and **GitHub Actions** flavours. Built from real-world experience reducing failed release rates from 15% to under 3% and production security incidents by ~40%.

## Pipeline stages

```
  Push to main
       │
       ▼
┌─────────────┐
│  Build &    │  Docker build + unit tests
│  Unit Test  │
└──────┬──────┘
       │
       ▼
┌─────────────┐
│    SAST     │  SonarQube static analysis
│    Scan     │  Quality Gate — blocks on failures
└──────┬──────┘
       │
       ▼
┌─────────────┐
│  Push to   │  Tag + push to AWS ECR
│    ECR      │
└──────┬──────┘
       │
       ▼
┌─────────────┐
│    DAST     │  OWASP ZAP dynamic scan
│    Scan     │  Blocks on HIGH severity findings
└──────┬──────┘
       │
       ▼
┌─────────────┐
│   Deploy    │  Helm rolling deploy
│  Staging    │  + automated smoke tests
└──────┬──────┘
       │
       ▼
┌─────────────┐
│   Manual    │  Human approval gate
│  Approval   │  in CircleCI / GitHub dashboard
└──────┬──────┘
       │
       ▼
┌─────────────┐
│   Deploy    │  Helm deploy to production
│ Production  │  + smoke tests
└──────┬──────┘
       │
   ┌───┴───┐
   │ Pass  │  Tag release image in ECR
   └───────┘
   ┌───┴───┐
   │  Fail │  Automated Helm rollback
   └───────┘
```

## Security gates

| Stage | Tool | Blocks pipeline? |
|-------|------|-----------------|
| Static analysis | SonarQube | Yes — on Quality Gate failure |
| Dynamic scan | OWASP ZAP | Yes — on HIGH severity findings |
| Manual approval | CircleCI / GitHub | Yes — requires human sign-off |
| Smoke test | curl health checks | Yes — on unhealthy response |
| Rollback | Helm rollback | Auto-triggered on deploy failure |

## Quick start

### CircleCI

1. Import this repo into your CircleCI project
2. Set these environment variables in CircleCI project settings:

| Variable | Description |
|----------|-------------|
| `APP_NAME` | Your application name |
| `ECR_REGISTRY` | AWS ECR registry URL |
| `AWS_REGION` | AWS region |
| `AWS_ACCESS_KEY_ID` | AWS credentials (use OIDC in production) |
| `AWS_SECRET_ACCESS_KEY` | AWS credentials |
| `EKS_CLUSTER_NAME` | EKS cluster name |
| `SONAR_HOST_URL` | SonarQube server URL |
| `SONAR_TOKEN` | SonarQube auth token |
| `STAGING_URL` | Staging service URL for smoke tests |
| `PRODUCTION_URL` | Production service URL for smoke tests |

3. Push to `main` — the pipeline runs automatically

### GitHub Actions

1. Copy `.github/workflows/deploy.yml` to your repo
2. Go to **Settings → Secrets** and add the same variables as above
3. Go to **Settings → Environments**, create `staging` and `production` environments
4. Add required reviewers to the `production` environment (this is the manual approval gate)

### Adapting the Helm chart

```bash
# Update image repo in your values file
helm upgrade --install myapp ./helm/app-chart \
  --set image.repository=<your-ecr-registry>/myapp \
  --set image.tag=<git-sha> \
  --values ./helm/app-chart/values-staging.yaml
```

## Design decisions

**Why DAST after ECR push, not before?**
ZAP scans a running container — it needs the real built image, not a locally tagged one. Pushing to ECR first ensures staging and the scan use the exact same image.

**Why `--atomic` in Helm deploy?**
If any pod fails to become ready within the timeout, Helm automatically rolls back. This means failed deploys never leave the cluster in a broken half-deployed state.

**Why `maxUnavailable: 0` in rolling update?**
Zero-downtime deploys. New pods must be ready before old ones are terminated. Slightly slower but safe for production traffic.

**Why `readOnlyRootFilesystem: true`?**
Prevents an attacker from writing malicious files to the container filesystem if they gain code execution. Combined with `allowPrivilegeEscalation: false` and dropping all capabilities, this is the minimum secure baseline for production containers.

**Why topology spread constraints?**
Spreads pods across nodes so a single node failure doesn't take down the whole service.

## Repo structure

```
devsecops-pipeline-template/
├── .circleci/
│   └── config.yml          # CircleCI full pipeline
├── .github/workflows/
│   └── deploy.yml          # GitHub Actions equivalent
├── .zap/
│   └── rules.tsv           # ZAP scan rule overrides
├── helm/app-chart/
│   ├── Chart.yaml
│   ├── values.yaml         # Base values
│   ├── values-staging.yaml
│   ├── values-production.yaml
│   └── templates/
│       └── deployment.yaml
└── scripts/
    ├── deploy.sh           # Helm deploy wrapper
    ├── rollback.sh         # Helm rollback
    ├── smoke-test.sh       # Health + readiness checks
    └── zap-check.sh        # ZAP results parser
```

## Author

**Shubham Nagpal** — DevOps/Platform Engineer
- GitHub: [github.com/devshubhamlearning](https://github.com/devshubhamlearning)
- LinkedIn: [linkedin.com/in/shubham-nagpal-509544141](https://www.linkedin.com/in/shubham-nagpal-509544141/)
