sample_records = [
  {
    oai_identifier: "oai:example.org:record-1",
    title: "Open Access Study on Metadata Harvesting",
    creators: ["A. Researcher", "B. Scientist"],
    description: "A sample open access article demonstrating OAI-PMH output.",
    publisher: "Example University Press",
    language: "en",
    resource_type: "article",
    publication_date: Date.new(2024, 6, 10),
    rights: "info:eu-repo/semantics/openAccess",
    license: "CC-BY-4.0",
    resource_url: "https://example.org/articles/record-1",
    doi: "10.1234/example.oa.1",
    funder_name: "European Commission",
    funder_identifier: "https://doi.org/10.13039/501100000780",
    project_identifier: "101000000",
    project_title: "Open Metadata Excellence",
    set_spec: "publications"
  },
  {
    oai_identifier: "oai:example.org:record-2",
    title: "Funded Research Output with Embargo",
    creators: ["C. Author"],
    description: "A funded output included in the OpenAIRE set via grant metadata.",
    publisher: "Research Institute",
    language: "en",
    resource_type: "dataset",
    publication_date: Date.new(2023, 11, 5),
    rights: "info:eu-repo/semantics/embargoedAccess",
    license: "CC-BY-NC-4.0",
    resource_url: "https://example.org/datasets/record-2",
    doi: "10.5678/example.ds.2",
    funder_name: "National Science Foundation",
    funder_identifier: "https://doi.org/10.13039/100000001",
    project_identifier: "NSF-2023-ABCDE",
    project_title: "Data Harvesting Benchmark",
    set_spec: "datasets"
  },
  {
    oai_identifier: "oai:example.org:record-3",
    title: "Closed Access Technical Report",
    creators: ["D. Contributor"],
    description: "A report not eligible for OpenAIRE unless funded.",
    publisher: "Private Lab",
    language: "en",
    resource_type: "report",
    publication_date: Date.new(2022, 2, 14),
    rights: "info:eu-repo/semantics/closedAccess",
    license: "All rights reserved",
    resource_url: "https://example.org/reports/record-3",
    doi: "10.9999/example.tr.3",
    set_spec: "reports"
  }
]

sample_records.each do |attrs|
  record = RepositoryRecord.find_or_initialize_by(oai_identifier: attrs[:oai_identifier])
  record.update!(attrs)
end
