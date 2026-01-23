# OpenAIRE-Compliant Metadata Harvesting Backend

Rails backend that exposes repository metadata via OAI-PMH with Dublin Core mapping and OpenAIRE-compatible set handling. It is designed for repositories that want to be harvested by OpenAIRE using standard OAI-PMH verbs and metadata formats.

## Features
- OAI-PMH endpoint at `GET /oai`
- Verbs: `Identify`, `ListMetadataFormats`, `ListSets`, `ListIdentifiers`, `ListRecords`, `GetRecord`
- Dublin Core (`oai_dc`) mapping aligned with OpenAIRE guidelines
- OpenAIRE OAF (`oai_openaire`) experimental mapping
- OpenAIRE OAI set (`setSpec=openaire`) based on access rights or funded project metadata
- Resumption tokens for paging

## Architecture
- **Data model**: `RepositoryRecord` represents one repository item
- **OAI-PMH controller**: `OaiController` renders XML responses for all verbs
- **Paging**: OAI resumption tokens are encoded/decoded via `OaiPmh::ResumptionToken`

## Pipeline Overview (end-to-end)
1. **Repository data** lives in the `repository_records` table.
2. **OAI-PMH request** hits `GET /oai`.
3. **Routing** (`config/routes.rb`) maps the request to `OaiController#index`.
4. **Verb dispatch** selects the appropriate response builder (Identify/ListRecords/etc.).
5. **Filtering** applies `set`, `from`, `until` parameters.
6. **Paging** applies offsets and returns a `resumptionToken` when needed.
7. **XML rendering** outputs `oai_dc` or `oai_openaire` metadata.

## File Responsibilities
- `app/controllers/oai_controller.rb`: Main OAI-PMH endpoint, verb handling, XML rendering.
- `app/models/repository_record.rb`: Data model + OpenAIRE eligibility logic.
- `app/services/oai_pmh/resumption_token.rb`: Encodes/decodes resumption tokens.
- `config/routes.rb`: Routes `GET /oai` to the controller.
- `db/migrate/*_create_repository_records.rb`: Creates schema for repository records.
- `db/seeds.rb`: Sample records for quick testing.
- `config/application.rb`: App-wide settings (UTC time zone, API-only).
- `config/environments/development.rb`: Dev settings; allows ngrok hosts for validation.

## Requirements
- Ruby 3.3+
- SQLite (default for local)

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

## Metadata Formats
### Dublin Core (`oai_dc`)
Mapped fields:
- `dc:title` ← `title`
- `dc:creator` ← `creators[]`
- `dc:description` ← `description`
- `dc:publisher` ← `publisher`
- `dc:language` ← `language`
- `dc:type` ← `resource_type`
- `dc:date` ← `publication_date`
- `dc:rights` ← `rights`, `license`
- `dc:identifier` ← `doi`, `resource_url`
- `dc:relation` ← `project_identifier` (grant agreement)

### OpenAIRE OAF (`oai_openaire`) — experimental
Outputs an `oaf:entity` with:
- `oaf:title` (dataCite title)
- `oaf:resulttype` (publication/dataset)
- `oaf:dateofacceptance`
- `oaf:publisher`
- `oaf:language`
- `oaf:description`
- `oaf:pid` (DOI)
- `oaf:bestlicense` (OPEN/CLOSED)
- `oaf:collectedfrom`
- `oaf:originalId`

## OpenAIRE Set Logic (`setSpec=openaire`)
A record is included in the OpenAIRE set when:
- it has a funded project identifier, **or**
- it is open access (based on `rights`/`license`)

## Paging / Resumption Tokens
`ListIdentifiers` and `ListRecords` return a `resumptionToken` when results exceed the page size (`PAGE_SIZE=25`). The token stores:
- metadataPrefix
- from/until
- setSpec
- cursor position

## Configuration
Set these environment variables to customize repository metadata:
- `OAI_REPOSITORY_NAME` (default: `OpenAIRE-Compliant Repository`)
- `OAI_ADMIN_EMAIL` (default: `admin@example.org`)
- `OAI_IDENTIFIER_PREFIX` (default: `oai:example.org`)

## Seed Data
`db/seeds.rb` creates three sample records:
- Open access article (OpenAIRE eligible)
- Funded dataset (OpenAIRE eligible)
- Closed report (not OpenAIRE eligible)

## OpenAIRE Validation (external)
OpenAIRE's harvester needs a public base URL. Submit your URL in the Provide/Validator workflow:
- https://provide.openaire.eu/
- Validator guide: https://www.openaire.eu/validator-registration-guide

## Troubleshooting
- **badVerb**: invalid or missing `verb` parameter
- **cannotDisseminateFormat**: unsupported `metadataPrefix`
- **noRecordsMatch**: no records for the given filters
- **badResumptionToken**: token is malformed or expired

## References
- OAI-PMH protocol: https://www.openarchives.org/OAI/openarchivesprotocol.html
- Dublin Core: https://www.dublincore.org/specifications/dublin-core/
- OpenAIRE Guidelines: https://guidelines.openaire.eu/
