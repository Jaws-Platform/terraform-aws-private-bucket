# Contributing

Use Node.js 24, OpenTofu 1.13.11 and the AWS provider version declared in `versions.tf`. From a clean checkout, run the same checks as CI.

```sh
npm ci
npm test
tofu fmt -check -recursive
tofu init -backend=false -lockfile=readonly
tofu validate
tofu test
```

Tests use a mock AWS provider and plan all six resources. The standalone example exercises the published module with the caller's provider. See [the example](examples/standalone/README.md).

### Scopes

| Scope | Covers |
| --- | --- |
| `bucket` | Bucket resources, policy, inputs, outputs, examples and tests |
| `commitlint` | Commit-message rules and fixtures |
| `workflows` | CI workflows and Dependabot configuration |
| `repo` | Repository documentation and tooling |
| `deps` | Dependency updates |
| `release` | Release Please configuration and release pull requests |

## Pull requests and releases

Open a pull request with a one-line Conventional Commit title, such as `feat(bucket): expose the bucket arn`. Fill in the pull request template and squash merge after the checks pass. The required checks are `commitlint`, `pr-title`, `commitlint-rules` and `module-tests`. [Repository conventions](https://github.com/JWall-Engineering/repository-template/blob/v0.5.0/repository-conventions.md)

Release Please prepares the version and changelog. Merging its pull request creates the semantic-version tag. The release workflow authenticates with the organization's release App through the main-only `release` environment. Apply repository settings with `scripts/apply-repo-settings.sh`. For each release, verify the tagged version resolves through the OpenTofu Registry and initialize the standalone example at that exact version before recording qualification.
