# OpenAIRE-Compliant Metadata Harvesting Backend

Rails backend that exposes repository metadata via OAI-PMH with Dublin Core mapping and OpenAIRE-compatible set handling.

## Features
- OAI-PMH endpoint at `GET /oai`
- Verbs: `Identify`, `ListMetadataFormats`, `ListSets`, `ListIdentifiers`, `ListRecords`, `GetRecord`
- Dublin Core (`oai_dc`) mapping aligned with OpenAIRE guidelines
- OpenAIRE OAF (`oai_openaire`) experimental mapping
- OpenAIRE OAI set (`setSpec=openaire`) based on access rights or funded project metadata
- Resumption tokens for paging

## Requirements
- Ruby 3.3+
- SQLite (default)

## Setup (local Ruby)
```bash
bundle install
bin/rails db:create db:migrate db:seed
bin/rails server
```

## Setup (Docker)
```bash
docker build -t openaire-oai .
docker run --rm -p 3000:3000 -v "$(pwd)":/rails openaire-oai bin/rails db:create db:migrate db:seed
docker run --rm -p 3000:3000 -v "$(pwd)":/rails openaire-oai bin/rails server -b 0.0.0.0
```

## OAI-PMH Examples
```bash
curl "http://localhost:3000/oai?verb=Identify"
curl "http://localhost:3000/oai?verb=ListMetadataFormats"
curl "http://localhost:3000/oai?verb=ListSets"
curl "http://localhost:3000/oai?verb=ListRecords&metadataPrefix=oai_dc"
curl "http://localhost:3000/oai?verb=ListRecords&metadataPrefix=oai_dc&set=openaire"
curl "http://localhost:3000/oai?verb=ListRecords&metadataPrefix=oai_openaire&set=openaire"
curl "http://localhost:3000/oai?verb=GetRecord&metadataPrefix=oai_dc&identifier=oai:example.org:record-1"
curl "http://localhost:3000/oai?verb=GetRecord&metadataPrefix=oai_openaire&identifier=oai:example.org:record-1"
```

## Configuration
Set these environment variables to customize repository metadata:
- `OAI_REPOSITORY_NAME` (default: `OpenAIRE-Compliant Repository`)
- `OAI_ADMIN_EMAIL` (default: `admin@example.org`)
- `OAI_IDENTIFIER_PREFIX` (default: `oai:example.org`)

## OpenAIRE Compliance Notes
OpenAIRE harvesters require:
- `metadataPrefix=oai_dc`
- `setSpec=openaire` for selective harvesting
- Funding information or open access rights for records in the OpenAIRE set

This implementation adds `openaire` to `setSpec` when a record is open access or includes a funded project identifier.

## OpenAIRE Validation (external)
OpenAIRE's harvester needs a public base URL. Use `ngrok` to expose your local server:
```bash
ngrok http 3000
```
Then submit the public URL in the OpenAIRE Provide/Validator workflow:
- https://provide.openaire.eu/
- Validator guide: https://www.openaire.eu/validator-registration-guide

### Render deployment (recommended for validation)
Deploy to Render for a stable public URL:
1. Push this repo to GitHub.
2. In Render, click **New** → **Blueprint**.
3. Select your GitHub repo and deploy using the included `render.yaml`.
4. Use the Render public URL as the OpenAIRE base URL.
