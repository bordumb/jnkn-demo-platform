# jnkn Demo Platform

[![jnkn compatible](https://img.shields.io/badge/jnkn-compatible-blue)](https://github.com/bordumb/jnkn)

Shared platform infrastructure module for [jnkn](https://github.com/bordumb/jnkn) demos.

This repository demonstrates how jnkn tracks dependencies across **remote Git repositories**. When you declare this as a dependency in your `jnkn.toml`, jnkn will:

1. Clone this repo to `~/.jnkn/cache/`
2. Parse the Terraform outputs
3. Stitch them to your application's environment variables
4. Detect breaking changes when outputs are renamed or removed

## Outputs

This platform module provides standard infrastructure outputs that services consume:

| Output | Typical Env Var | Description |
|--------|-----------------|-------------|
| `datadog_api_endpoint` | `DD_API_ENDPOINT` | Datadog API for metrics |
| `log_aggregator_url` | `LOG_URL` | Central logging endpoint |
| `tracing_endpoint` | `TRACE_ENDPOINT` | APM tracing collector |
| `vpc_id` | - | Shared VPC ID |
| `private_subnet_ids` | - | Private subnet IDs |
| `kms_key_arn` | - | Encryption key ARN |

## Usage with jnkn

### 1. Add as a dependency

In your project's `jnkn.toml`:

```toml
[project]
name = "my-service"
version = "1.0.0"

[dependencies]
platform = { git = "https://github.com/bordumb/jnkn-demo-platform.git", branch = "main" }
```

### 2. Map outputs to environment variables

```toml
[mappings]
"platform:output:datadog_api_endpoint" = "env:DD_API_ENDPOINT"
"platform:output:log_aggregator_url" = "env:LOG_URL"
```

### 3. Install dependencies

```bash
jnkn install
```

This fetches the repo and generates a lockfile (`jnkn.lock`) pinning the exact commit SHA.

### 4. Scan for issues

```bash
jnkn scan
```

jnkn will now include this remote module in its dependency graph and detect any mismatches.

## Local Development

To develop against a local checkout instead of fetching from GitHub:

```toml
[tool.jnkn.sources]
platform = { path = "../platform-local" }
```

This is useful when:
- You're modifying platform outputs and testing downstream impact
- You're working offline
- You want faster iteration without git fetches

## Lockfile

When you run `jnkn install` or `jnkn lock`, a `jnkn.lock` file is created:

```toml
[package.platform]
git = "https://github.com/bordumb/jnkn-demo-platform.git"
rev = "abc123def456789..."
branch = "main"
locked_at = "2024-01-15T10:30:00Z"
```

This ensures reproducible builds - everyone on your team uses the exact same version.

## Breaking Change Detection

If this module renames an output (e.g., `datadog_api_endpoint` → `dd_endpoint`), any service depending on the old name will see:

```
⚠️  Orphaned environment variable: DD_API_ENDPOINT
    Previously provided by: platform:output:datadog_api_endpoint
    This output no longer exists in the platform module.
```

This is the core value of jnkn - catching these cross-repository breaking changes **before** they hit production.

## License

MIT - See [LICENSE](LICENSE)
