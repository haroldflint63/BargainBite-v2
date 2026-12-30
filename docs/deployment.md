# Deployment

The live site runs on Vercel. This page explains how a change gets there, which settings it needs, and how to run BargainByte in a container or on AWS instead.

## What runs where

```mermaid
flowchart LR
    subgraph browser [Student's browser]
        app[Flutter app]
        store[(Browser storage)]
        app --- store
    end
    subgraph vercel [Vercel]
        files[Web files on the CDN]
        api[API functions<br/>hold the keys]
    end
    subgraph keyed [Services with a key]
        groq[Groq]
        pinecone[Pinecone]
        ocr[OCR.space]
        cohere[Cohere]
    end
    subgraph open [Public data, no key]
        weather[Weather, satellites,<br/>maps, recipes]
        dining[CSUN dining status]
    end
    db[(Supabase<br/>PostgreSQL)]

    files --> app
    app -- same site only --> api
    api -- key added here --> keyed
    api --> dining
    app --> weather
    app -. optional, row-level security .-> db
```

Everything inside the browser can be read and changed by its user. That is why keys and prompts are on the server, and why the database checks each row itself. Every service outside the browser may fail. The app then uses the fallback in the next table.

## Settings

Every setting is optional. Copy `.env.example` to `.env` for your own computer, and never commit it.

| Setting | Where it is read | Used for | Without it |
|---|---|---|---|
| `GROQ_API_KEY` | Server | Assistant, voice, photos of schedules and pantries, week advice | Answers and tips come from the app's own rules. Classes and food are typed in |
| `PINECONE_API_KEY` | Server | Recipe search by meaning | The search compares words, and says so |
| `OCR_SPACE_API_KEY` | Server | Reading receipts | Meals are logged by hand |
| `COHERE_API_KEY` | Server | Writing out short names on receipts | Names stay as printed, and rules sort them |
| `AGENT_MODEL`, `GROQ_MODEL`, `COHERE_MODEL` | Server | Choosing other models | The defaults in `.env.example` |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | Build | Copy of the class schedule | Classes stay in the browser only |
| `AI_PROXY_URL` | Build | An API for `flutter run` | Release builds use the API next to them |

**Server** settings are secrets. On Vercel, set them under **Settings → Environment Variables**. **Build** settings end up inside the app, where anyone can read them, so only public values belong there. For automatic deployments they are GitHub secrets, only to have them in one place.

To check which keys a server has, open `/api/health`.

## From a change to the live site

```mermaid
flowchart LR
    PR[Pull request] --> CI
    subgraph CI [GitHub Actions: CI]
        a[App tests]
        b[Pictures of pages]
        c[Server and database]
        d[Browser tests]
        e[Data and models]
        f[Documents]
        g[Container, AWS definition]
    end
    CI -- all pass, reviewed --> main[main branch]
    main --> CI2[CI again] -- all pass --> build[Build web]
    build --> deploy[vercel deploy --prod] --> smoke[Smoke test<br/>of the live site]
    smoke -- fails --> back[vercel rollback]
```

A push to `main` starts CI. When all jobs pass, `.github/workflows/deploy-vercel.yml` builds that commit, deploys it and runs `scripts/smoke_test.sh` against the live address. Rolling back is a manual step.

The workflow needs three GitHub secrets: `VERCEL_TOKEN`, `SUPABASE_URL` and `SUPABASE_ANON_KEY`. The last two may be missing.

## Deploy by hand

You need Flutter 3.29.2, Python 3 and the [Vercel CLI](https://vercel.com/docs/cli), signed in to the project's team.

```bash
./scripts/build_web.sh
cd bb_app/build/web
vercel link                 # once
vercel deploy --prod
cd - && ./scripts/smoke_test.sh https://bargainbyte-csun.vercel.app
```

`build_web.sh` builds the app, copies the API next to it and writes one page for each recipe. Without `--prod`, Vercel creates a private preview.

If something is wrong after a deployment, go back to the one before:

```bash
vercel rollback
```

Browsers get a new version on the next visit. A visitor with the old version open keeps it until the page is loaded again.

## Database

Follow [Setting it up](database-schema.md#setting-it-up). Migrations are run by hand in the SQL editor, before the app that needs them is deployed. The app also works with a database that has not been migrated.

## In a container

```bash
docker compose up --build   # http://localhost:8080
```

The image holds the web app and the API. It reads keys from `.env` when it starts and reports its health to Docker. There is no database container, because the app does not need one. This setup is meant for local use: it has no HTTPS, and no limit across several copies.

## On AWS

`infra/aws` describes the same site on AWS with Terraform: a private S3 bucket and CloudFront for the web files, and API Gateway with a Lambda function for the API. Keys are in Parameter Store, logs are kept for 14 days, and a budget alert writes when spending nears the limit.

> **Not in use.** The definition is checked and tested against an imitation of AWS. It has never been applied to a real account. Applying it creates resources that can cost money.

```bash
./scripts/build_web.sh
cd infra/aws
terraform init
terraform test                                     # needs no account
terraform plan -var alert_email=you@example.com    # shows what would be created
terraform apply -var alert_email=you@example.com   # creates it

aws ssm put-parameter --type SecureString \
  --name /bargainbyte/GROQ_API_KEY --value "$GROQ_API_KEY"    # and the other keys
aws s3 sync ../../bb_app/build/web "s3://$(terraform output -raw bucket)" \
  --delete --exclude 'api/*' --cache-control 'public, max-age=0, must-revalidate'
aws cloudfront create-invalidation --paths '/*' \
  --distribution-id "$(terraform output -raw distribution)"
../../scripts/smoke_test.sh "$(terraform output -raw url)"
```

The budget alert does not stop spending. Requests are limited to 10 a second for the whole site, which caps the bill. `terraform destroy` removes everything, once the bucket is empty.

## On Render

`render.yaml` hosts the web files without the API. Features that need the API then use their fallbacks.

## Growing

With many students at once, these limits come first:

1. **Free plans.** Groq allows 100 requests a day for each model. The next step is a paid plan with a spending limit.
2. **Request limits per copy.** Each running copy of the API counts requests in its own memory. A shared counter would make the limit exact.
3. **Dining status.** One answer is shared for 10 minutes through the CDN, so more students do not mean more requests to CSUN.

Everything else grows with the CDN, because routes, plans and rankings are worked out on the student's device.
