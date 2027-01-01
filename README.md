# GitHub Action for Gitleaks (retired)

> [!WARNING]
> **This action retired on January 1, 2027. [v3.0.0](https://github.com/DariuszPorowski/github-action-gitleaks/releases/tag/v3.0.0) is the final release.**
> No version of this action will receive bug fixes, security patches, or rule updates.
> The repository is intended as a read-only archive. [Migrate existing workflows](#migration) rather than adopting this action.

This Docker action runs [Gitleaks](https://github.com/gitleaks/gitleaks) in GitHub Actions.
The retirement follows the [upstream announcement](https://github.com/gitleaks/gitleaks#readme) that Gitleaks is feature-complete and will receive security patches only.

## Migration

For Git history scans, use the [Gitleaks CLI](https://github.com/gitleaks/gitleaks#usage) (`gitleaks git`) or the [official Gitleaks action](https://github.com/gitleaks/gitleaks-action). The official action has different configuration and outputs, and requires a license key for organization repositories. The upstream maintainer is also developing [Betterleaks](https://github.com/betterleaks/betterleaks).

If you rely on the bundled Microsoft CredScan rules, copy [UDMSecretChecks.toml](.gitleaks/UDMSecretChecks.toml) into your repository and pass its path with `--config` or `GITLEAKS_CONFIG`. It extends the Gitleaks defaults. Check your scan range, failure conditions, and report consumers before removing the old step.

## Final v3 release

Existing workflows can use `DariuszPorowski/github-action-gitleaks@v3` or `@v3.0.0`. The `v2` tag stays on its existing release. Changing to `v3` keeps the same input and output names, with these differences:

- `v3` pins the [Gitleaks v8.30.1](https://github.com/gitleaks/gitleaks/releases/tag/v8.30.1) image by digest. Unlike `v2`, it does not pull `latest` or pick up upstream patches.
- Each run emits a retirement warning. The warning itself does not fail the step.
- Custom `exit_code` and `max_decode_depth` values are honored instead of being reset to zero. Workflows with a custom nonzero `exit_code` can now fail on findings as intended.
- Paths and `log_opts` are passed as literal arguments. Remove shell quoting around paths with spaces. The `command` output now shows shell-escaped arguments.

The following reference is for existing workflows on Linux runners with Docker.

## Inputs

| Name | Default | Description |
|------|---------|-------------|
| `source` | `$GITHUB_WORKSPACE` | Directory relative to the workspace to scan. |
| `config` | `/.gitleaks/UDMSecretChecks.toml` | Bundled rules. To use your own file, specify its path relative to the workspace. |
| `baseline_path` | Not set | Path to a baseline report of findings to ignore. |
| `report_format` | `json` | Report format: `json`, `csv`, or `sarif`. |
| `no_git` | `false` | Scan the directory contents instead of Git history. |
| `redact` | `true` | Redact secrets from logs and standard output. |
| `fail` | `true` | Fail the step on the configured finding exit code. Set to `false` to keep the code in `outputs.exitcode` without failing the step. |
| `verbose` | `true` | Include verbose scan output. |
| `log_level` | `info` | Log level: `trace`, `debug`, `info`, `warn`, `error`, or `fatal`. |
| `exit_code` | `1` | Gitleaks exit code for findings. Use a code such as `2` to distinguish findings from scan errors that exit with `1`. |
| `log_opts` | Not set | Options passed to `git log` for history scans. |
| `max_decode_depth` | `0` | Maximum recursive decoding depth. Zero disables decoding. |
| `follow_symlinks` | `false` | Follow file symlinks. |

All inputs are optional. On `pull_request` events, the action scans the workspace using the two parents of the GitHub merge commit and `--no-merges --first-parent BASE...HEAD`. This overrides `source`, `log_opts`, and `no_git`. If either parent is unavailable, the step fails before scanning.

## Outputs

| Name | Description |
|------|-------------|
| `exitcode` | Gitleaks exit code before applying `fail`. With the defaults, `1` can mean findings or a scan error. |
| `result` | Scan summary. |
| `output` | Standard output from Gitleaks. |
| `command` | Shell-escaped Gitleaks command. |
| `report` | Report path relative to the workspace, for example `gitleaks-report.json`. |

## Example usage

Run `actions/checkout` first. Use `fetch-depth: 0` for history scans so both parents of a pull request merge commit are available.

### Pull request with a summary comment

```yaml
name: Secret Scan

on: pull_request

permissions:
  contents: read
  pull-requests: write

jobs:
  gitleaks:
    runs-on: ubuntu-26.04
    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 0
          persist-credentials: false

      - name: Run Gitleaks
        id: gitleaks
        uses: DariuszPorowski/github-action-gitleaks@v3
        with:
          exit_code: 2
          fail: false

      - name: Post PR comment
        if: steps.gitleaks.outputs.exitcode == '2' && github.event.pull_request.head.repo.full_name == github.repository
        uses: actions/github-script@v9
        with:
          script: |
            await github.rest.issues.createComment({
              ...context.repo,
              issue_number: context.issue.number,
              body: 'Gitleaks found potential secrets. Review the scan results in GitHub Actions.'
            })
```

### With a SARIF report

Use these steps in a job with `contents: read` and `security-events: write` where [GitHub code scanning is available](https://docs.github.com/en/code-security/code-scanning/integrating-with-code-scanning/uploading-a-sarif-file-to-github).

```yaml
- uses: actions/checkout@v7
  with:
    fetch-depth: 0
    persist-credentials: false

- name: Run Gitleaks
  id: gitleaks
  uses: DariuszPorowski/github-action-gitleaks@v3
  with:
    report_format: sarif
    exit_code: 2
    fail: false

- name: Upload SARIF report
  if: steps.gitleaks.outputs.exitcode == '2'
  uses: github/codeql-action/upload-sarif@v4
  with:
    sarif_file: ${{ steps.gitleaks.outputs.report }}
```

### With a JSON report and custom rules

Treat scan reports as sensitive. Review who can access artifacts before uploading them.

```yaml
- uses: actions/checkout@v7
  with:
    fetch-depth: 0
    persist-credentials: false

- name: Run Gitleaks
  id: gitleaks
  uses: DariuszPorowski/github-action-gitleaks@v3
  with:
    config: MyGitleaksConfigs/MyGitleaksConfig.toml

- name: Upload JSON report
  uses: actions/upload-artifact@v7
  if: failure() && steps.gitleaks.outputs.report != ''
  with:
    name: gitleaks
    path: ${{ steps.gitleaks.outputs.report }}
```

## Acknowledgments

Thanks to [Zachary Rice](https://github.com/zricethezav) for Gitleaks, [Jesse Houwing](https://github.com/jessehouwing) for the [Azure rules](.gitleaks/UDMSecretChecks.toml), [C.J. May](https://github.com/lawndoc), and [everyone who contributed](https://github.com/DariuszPorowski/github-action-gitleaks/graphs/contributors) to this action.

## How do I remove a secret from Git history?

Revoke or rotate the exposed credential first. Then follow GitHub's guide to [removing sensitive data from a repository](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository).

[MIT license](LICENSE)
