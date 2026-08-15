# terraform-aws-network-foundation

The AWS networking layer every other stack in this portfolio builds on. Multi-AZ VPCs for `dev` and `prod`,
remote state with locking, and GitHub Actions deployment authenticated by OIDC rather than access keys.

Built from [`terraform-modules-library//modules/vpc`](https://github.com/Saikiran6650/terraform-modules-library).

## Problem

Every AWS project needs a network before it needs anything else, and in practice the network gets rebuilt from
scratch each time — usually into the default VPC, usually with subnets that were sized by guesswork, usually
without flow logs. Three problems follow:

1. **No shared foundation.** Each stack invents its own topology, so nothing can talk to anything else without
   a bespoke exception, and no two environments fail the same way.
2. **State lives on a laptop.** Local state means one person can apply, nobody else can see what exists, and a
   disk failure loses the record of what was built.
3. **CI holds long-lived AWS keys.** An access key in repository secrets is a credential that never expires,
   is invisible once set, and is the single most common cause of cloud compromise originating from a repository.

## Objective

Provide one deliberately-designed network per environment, with:

- **Isolated state per environment.** A mistake in dev cannot corrupt or lock prod, and both can be applied
  concurrently.
- **Zero long-lived credentials.** GitHub Actions authenticates via OIDC; the trust policy pins the exact
  repository and ref allowed to assume each role.
- **Separated read and write.** Pull requests assume a read-only plan role. Only the protected branch, behind
  a required reviewer, can assume the apply role.
- **Reviewable changes.** Every pull request gets the plan posted as a comment before anyone approves it.

## Architecture

```
                          ┌──────────────────────────┐
                          │  bootstrap/  (run once)  │
                          │  S3 state bucket         │
                          │  DynamoDB lock table     │
                          │  GitHub OIDC provider    │
                          │  plan role / apply role  │
                          └────────────┬─────────────┘
                                       │ provides backend + roles
              ┌────────────────────────┴────────────────────────┐
              │                                                 │
   ┌──────────▼───────────┐                        ┌────────────▼─────────┐
   │  environments/dev    │                        │  environments/prod   │
   │  10.10.0.0/16        │                        │  10.20.0.0/16        │
   │  2 AZs               │                        │  3 AZs               │
   │  1 shared NAT        │                        │  1 NAT per AZ        │
   │  flow logs, 7d       │                        │  flow logs, 90d      │
   └──────────┬───────────┘                        └────────────┬─────────┘
              │                                                 │
              └────────── modules/vpc @ v0.1.0 ─────────────────┘

   Each VPC: public tier (ALB, NAT) → private tier (compute, egress via NAT)
             data tier (RDS, cache) with NO egress route at all
             S3 + DynamoDB gateway endpoints on private and data route tables
```

The two CIDRs deliberately do not overlap, so the environments can be peered or attached to a Transit Gateway
later without renumbering.

## Repository structure

```
bootstrap/            State bucket, lock table, OIDC provider and CI roles. Applied once, locally.
environments/dev/     Root module. Own state key. 2 AZs, cost-optimised.
environments/prod/    Root module. Own state key. 3 AZs, availability-optimised.
.github/workflows/
  terraform.yml       fmt, tflint, Checkov, gitleaks, plan-on-PR, gated apply
  drift.yml           Scheduled read-only plan; opens an issue when reality diverges
```

## Prerequisites

- Terraform >= 1.6.0
- An AWS account, and credentials with administrative access **for the bootstrap step only**
- A GitHub repository with Actions enabled

## Setup

Bootstrap runs once per account, from your machine, with your own credentials. Everything after that runs in CI.

```bash
cd bootstrap
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars: set a globally unique state_bucket_name and your github_owner
terraform init
terraform plan
terraform apply
```

Then record the outputs:

```bash
terraform output state_bucket_name   # goes into each environment's backend block
terraform output plan_role_arn       # repository variable AWS_PLAN_ROLE_ARN
terraform output apply_role_arn      # repository variable AWS_APPLY_ROLE_ARN
```

Set the two role ARNs as **repository variables** (Settings → Secrets and variables → Actions → Variables).
They are ARNs, not secrets — an ARN is useless without a matching OIDC trust, which is exactly the point.

Replace `tfstate-CHANGEME-123456789012` in `environments/dev/versions.tf` and `environments/prod/versions.tf`
with the bucket name. This is the only value in the repository that must be edited by hand.

Finally, in Settings → Environments, create `dev` and `prod`, and add required reviewers to `prod`.

### Deploying

```bash
terraform -chdir=environments/dev init
terraform -chdir=environments/dev plan
```

Or, normally: open a pull request. CI plans both environments and posts the diffs. Merging to `main` applies
dev, then waits for a reviewer before applying prod.

## Design decisions

**Bootstrap has no backend, and that is deliberate.** It creates the bucket that every other layer stores state
in, so it cannot store its own state there on first run. Its state stays local and uncommitted. This is a
genuine trade-off: the bootstrap layer is applied roughly once per account and creates no secrets, so the cost
of local state is low. If you want it durable, run `terraform init -migrate-state` after the first apply to move
it into the bucket it just created.

**Directories per environment, not workspaces.** Workspaces share one root module and one backend key prefix,
which makes it easy to apply to the wrong environment and impossible to let dev and prod differ structurally.
Directories cost some duplication — `variables.tf` is similar in both — but the duplication is visible and the
differences between environments (AZ count, NAT strategy, retention) are stated in code rather than hidden in a
conditional. For two environments, explicit beats clever.

**The module is pinned to a tag, not a branch.** A branch source means the same commit can produce two different
plans a week apart because someone pushed to the module repository. Promotion is then a version bump in a pull
request: dev gets the new tag first, prod gets the same tag after dev has proven it.

**Plan and apply are separate roles.** The plan role is `ReadOnlyAccess` plus state access, and can be assumed
from any pull request. The apply role can only be assumed from `refs/heads/main` — `StringEquals` on the `sub`
claim, not `StringLike`, because a wildcard would let a fork's pull request branch assume it.

**The apply role is not PowerUser.** Its policy covers VPC networking, flow log destinations under
`/aws/vpc/*`, and IAM roles matching `*-vpc-flow-logs`. If this workflow is ever compromised, the blast radius
is the network layer, not the account.

**Drift detection is scheduled, not hoped for.** Somebody eventually clicks something in the console during an
incident. A weekday `plan -detailed-exitcode` catches it and opens an issue, rather than letting the surprise
appear inside an unrelated apply three weeks later.

## Trade-offs and limitations

- **Single AWS account.** A real organisation separates dev and prod into different accounts, which gives a hard
  IAM boundary rather than a policy-based one. This repository uses one account with separate state and roles;
  moving to AWS Organizations with per-account state is the natural next step and is not implemented here.
- **DynamoDB locking rather than S3 native locking.** Terraform 1.10 added `use_lockfile`, which removes the
  table entirely. The `required_version` floor here is 1.6, so DynamoDB stays; the migration is a one-line
  backend change once the floor moves.
- **Dev's single NAT gateway is a real single point of failure.** An AZ outage removes egress for the whole dev
  environment. That is an accepted trade for roughly two thirds off the NAT bill, and it is why prod does not
  do the same thing.
- **`ec2:*Vpc*`-style wildcards in the apply policy.** These are narrower than `ec2:*` but wider than an
  enumerated action list. Enumerating every action makes the policy break every time the provider adds one;
  the pattern here is a deliberate middle position, not an oversight.
- **No IPv6, no Transit Gateway, no NACLs.** Inherited from the module. See its README for reasoning.

## Cost

Approximate `us-east-1` list prices at idle, before data transfer:

| | dev | prod |
|---|---|---|
| NAT gateways | 1 × ~$33/mo | 3 × ~$33/mo = ~$99/mo |
| S3 / DynamoDB gateway endpoints | free | free |
| Flow logs (CloudWatch ingestion) | volume-dependent, 7d retention | volume-dependent, 90d retention |
| VPC, subnets, route tables, IGW | free | free |
| State bucket and lock table | cents | cents |

NAT is essentially the entire bill. If cost matters more than egress availability, `single_nat_gateway = true`
in prod drops it to roughly $33/month — with the AZ dependency that implies.

## Testing

```bash
terraform fmt -recursive -check
terraform -chdir=environments/dev init -backend=false && terraform -chdir=environments/dev validate
terraform -chdir=environments/prod init -backend=false && terraform -chdir=environments/prod validate
tflint --recursive
checkov -d . --framework terraform
```

CI runs all of the above on every pull request, then plans against real AWS using the read-only role.

## Troubleshooting

**`Error acquiring the state lock`** — a previous run was interrupted. Confirm nothing is actually running,
then `terraform force-unlock <LOCK_ID>`. Do not force-unlock while an apply may still be in flight.

**`Error: error configuring S3 Backend: no valid credential sources`** — the OIDC role was not assumed. Check
that the job has `permissions: id-token: write` and that `vars.AWS_PLAN_ROLE_ARN` is set.

**`Not authorized to perform sts:AssumeRoleWithWebIdentity`** — the `sub` claim did not match the trust policy.
Compare the claim in the run log against `github_owner`, `github_repositories` and `apply_branch` in the
bootstrap tfvars. A pull request from a fork will not match, by design.

**Plan proposes destroying subnets after an AZ list change** — removing an AZ from the middle of the list is a
destructive change to that zone's subnets. The module keys subnets by AZ so the damage is limited to that zone,
but it is still a destroy. Add zones at the end; remove them deliberately.

## Future improvements

- Split dev and prod into separate AWS accounts under Organizations
- Terratest coverage that applies dev in a sandbox account and asserts the data tier has no egress route
- Interface endpoints for the services the workloads actually use, once those workloads exist
- Migrate to S3 native state locking when the Terraform floor moves to 1.10+

## License

MIT — see [LICENSE](LICENSE).
