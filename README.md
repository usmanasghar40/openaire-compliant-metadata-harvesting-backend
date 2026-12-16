# OpenAIRE-Compliant Metadata Harvesting Backend

[![tests](https://github.com/usmanasghar40/openaire-compliant-metadata-harvesting-backend/actions/workflows/tests.yml/badge.svg)](https://github.com/usmanasghar40/openaire-compliant-metadata-harvesting-backend/actions/workflows/tests.yml)
![Rails 7.1](https://img.shields.io/badge/rails-7.1-red)
![OAI-PMH 2.0](https://img.shields.io/badge/OAI--PMH-2.0-blue)

A Rails API that lets [OpenAIRE](https://www.openaire.eu/), or any other OAI-PMH harvester, collect
a repository's metadata. It implements the six OAI-PMH verbs, maps records to Dublin Core and to an
experimental OpenAIRE format, and builds the OpenAIRE set from open-access and funding information.

```mermaid
sequenceDiagram
    participant H as Harvester
    participant C as OaiController
    participant DB as repository_records
    H->>C: GET /oai?verb=ListRecords&metadataPrefix=oai_dc&set=openaire
    C->>DB: open access or funded, ordered by datestamp
    DB-->>C: first 25 records
    C-->>H: XML + resumptionToken
    H->>C: GET /oai?verb=ListRecords&resumptionToken=...
    C-->>H: remaining records + empty resumptionToken
```

## Quick start

With Docker:

```bash
docker build -t openaire-oai .
docker run --rm -p 3000:3000 -e RAILS_ENV=development openaire-oai \
  bash -c "bin/rails db:prepare db:seed && bin/rails server -b 0.0.0.0"
```

Or with Ruby 3.3:

```bash
bundle install
bin/rails db:prepare db:seed
bin/rails server
```

Then:

```bash
curl "http://localhost:3000/oai?verb=Identify"
curl "http://localhost:3000/oai?verb=ListSets"
curl "http://localhost:3000/oai?verb=ListRecords&metadataPrefix=oai_dc&set=openaire"
curl "http://localhost:3000/oai?verb=GetRecord&metadataPrefix=oai_openaire&identifier=oai:example.org:record-1"
```

## Tests

```bash
bin/rails db:test:prepare test
```

Integration tests call `/oai` and parse the XML: verbs and formats, the OpenAIRE set rules,
date filtering, paging with resumption tokens and the protocol's error codes. CI also builds the
Docker image and harvests from the running container.

## Where to look

| File | Responsibility |
|---|---|
| `app/controllers/oai_controller.rb` | verbs, filtering, paging, XML rendering |
| `app/models/repository_record.rb` | data model and OpenAIRE eligibility |
| `app/services/oai_pmh/resumption_token.rb` | stateless paging tokens |
| `db/seeds.rb` | three sample records (open, funded, closed) |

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
