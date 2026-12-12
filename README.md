# docs-portal

One [Zensical](https://zensical.org) site for the documentation of every repository in the organisation.

```
repo A/docs ─┐
repo B/docs ─┼─ scripts/sync.py ─► docs/<repo>/ ─► zensical build ─► site/ ─► rsync ─► nginx on your server
repo C/docs ─┘
```

Each repository keeps its own docs in its own `docs/` folder (repos without one
contribute their `README.md`). This repo only holds the list of repos, the site
config and the build pipeline. The `docs/` folder here is generated: don't edit it,
except for an optional hand-written `docs/index.md` home page.

## 1. Set up this repo

1. Create a repo `docs-portal` in your org and push these files.
2. Edit `repos.yml`: set `org` and list your repositories.
3. Edit `zensical.toml`: `site_name`, `site_url`, `repo_url`, theme, colours.
   Don't add a `nav` there: `sync.py` generates it (see below).
4. The included `.gitignore` keeps generated files (`docs/`, `site/`,
   `zensical.generated.toml`) out of git, except an optional hand-written `docs/index.md`.

### How the navigation is built

`scripts/sync.py` copies the docs, then writes `zensical.generated.toml`:
your `zensical.toml` plus a `nav` with one tab per repo (titled from `repos.yml`)
containing every page of that repo. Builds always use the generated file
(`-f zensical.generated.toml`); `build.sh` and the workflow do this for you.

Try it locally:

```bash
export DOCS_TOKEN=github_pat_...    # only needed for private repos
./build.sh serve                    # http://localhost:8000
```

## 2. Prepare the server (once)

```bash
sudo apt install nginx rsync certbot python3-certbot-nginx
sudo adduser --disabled-password deploy
sudo mkdir -p /var/www/docs && sudo chown deploy: /var/www/docs
sudo cp deploy/nginx-docs.conf /etc/nginx/sites-available/docs   # set server_name first
sudo ln -s ../sites-available/docs /etc/nginx/sites-enabled/docs
sudo nginx -t && sudo systemctl reload nginx
sudo certbot --nginx -d docs.example.com
```

Create a deploy key and allow it for the `deploy` user:

```bash
ssh-keygen -t ed25519 -f docs_deploy -N ""                 # on your machine
# put docs_deploy.pub into /home/deploy/.ssh/authorized_keys on the server
ssh-keyscan docs.example.com                                # output -> DEPLOY_KNOWN_HOSTS
```

## 3. Secrets

In **docs-portal → Settings → Secrets and variables → Actions**:

| Secret | Value |
|---|---|
| `DOCS_TOKEN` | Fine-grained token, resource owner = your org, access to the listed repos, permission **Contents: Read-only** |
| `DEPLOY_SSH_KEY` | contents of `docs_deploy` (private key) |
| `DEPLOY_KNOWN_HOSTS` | output of `ssh-keyscan` |
| `DEPLOY_HOST` | `docs.example.com` |
| `DEPLOY_USER` | `deploy` |

Set these as **organisation secrets** if you prefer to manage them in one place.

## 4. Rebuild automatically when a repo's docs change

Copy `deploy/notify-docs.yml` into each source repo as
`.github/workflows/notify-docs.yml` (change `my-org`), and add a secret
`DOCS_DISPATCH_TOKEN` there: a fine-grained token with access to
`docs-portal` only, permission **Contents: Read and write** (that's what the
dispatch API requires). As an org secret, you set it once for all 8 repos.

Without this step the site still rebuilds nightly and on manual runs.

## Day to day

- **Add a repo:** add it to `repos.yml`, push. Done.
- **Write docs:** in each repo's `docs/` folder, as usual. Use `index.md` as the
  section start page; it falls back to the repo's README.
- **Page order inside a repo:** `index.md` (or `README.md`) first, then pages
  alphabetically, then subfolders as sub-sections. For a custom order, prefix file
  names (`01-install.md`, `02-usage.md`). Menu titles come from each page's first
  `# Heading`, not the file name.
- **Links to code** (`../src/foo.py`) can't resolve on the combined site. Link to
  the file on GitHub instead.

## No GitHub Actions? Build on the server

Clone this repo on the server, then add a cron job (`crontab -e` as `deploy`):

```
*/15 * * * * cd /home/deploy/docs-portal && git pull -q && DOCS_TOKEN=... ./build.sh >/tmp/docs.log 2>&1 && rsync -a --delete site/ /var/www/docs/
```

## About Zensical

Zensical is the successor to Material for MkDocs, from the same team. It is still
pre-1.0, so `requirements.txt` pins it to the 0.1.x series. When you upgrade,
run `./build.sh serve` locally first. Zensical does not run MkDocs plugins; this
setup doesn't need any.
