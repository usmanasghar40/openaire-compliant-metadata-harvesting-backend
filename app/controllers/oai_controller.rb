require "builder"

class OaiController < ApplicationController
  OAI_NAMESPACE = "http://www.openarchives.org/OAI/2.0/"
  OAI_SCHEMA = "http://www.openarchives.org/OAI/2.0/OAI-PMH.xsd"
  OAI_DC_NAMESPACE = "http://www.openarchives.org/OAI/2.0/oai_dc/"
  OAI_DC_SCHEMA = "http://www.openarchives.org/OAI/2.0/oai_dc.xsd"
  DC_NAMESPACE = "http://purl.org/dc/elements/1.1/"
  OAI_OPENAIRE_NAMESPACE = "http://namespace.openaire.eu/oaf"
  OAI_OPENAIRE_SCHEMA = "https://www.openaire.eu/schema/latest/oaf.xsd"

  GRANULARITY = "YYYY-MM-DD"
  PAGE_SIZE = 25

  def index
    case params[:verb].to_s
    when "Identify"
      render xml: identify_response
    when "ListMetadataFormats"
      render xml: list_metadata_formats_response
    when "ListSets"
      render xml: list_sets_response
    when "ListIdentifiers"
      render xml: list_identifiers_response
    when "ListRecords"
      render xml: list_records_response
    when "GetRecord"
      render xml: get_record_response
    else
      render xml: error_response("badVerb", "Unknown or missing verb")
    end
  end

  private

  def identify_response
    build_response do |xml|
      xml.Identify do
        xml.repositoryName oai_repository_name
        xml.baseURL request_base_url
        xml.protocolVersion "2.0"
        xml.adminEmail oai_admin_email
        xml.earliestDatestamp earliest_datestamp
        xml.deletedRecord "no"
        xml.granularity GRANULARITY
      end
    end
  end

  def list_metadata_formats_response
    build_response do |xml|
      xml.ListMetadataFormats do
        xml.metadataFormat do
          xml.metadataPrefix "oai_dc"
          xml.schema OAI_DC_SCHEMA
          xml.metadataNamespace OAI_DC_NAMESPACE
        end
        xml.metadataFormat do
          xml.metadataPrefix "oai_openaire"
          xml.schema OAI_OPENAIRE_SCHEMA
          xml.metadataNamespace OAI_OPENAIRE_NAMESPACE
        end
      end
    end
  end

  def list_sets_response
    sets = RepositoryRecord.distinct.pluck(:set_spec).compact.reject(&:blank?)
    include_openaire = RepositoryRecord.openaire_eligible.exists?

    return error_response("noSetHierarchy", "No set hierarchy available") if sets.empty? && !include_openaire

    build_response do |xml|
      xml.ListSets do
        if include_openaire
          xml.set do
            xml.setSpec "openaire"
            xml.setName "OpenAIRE"
          end
        end

        sets.each do |set_spec|
          xml.set do
            xml.setSpec set_spec
            xml.setName set_spec
          end
        end
      end
    end
  end

  def list_identifiers_response
    if params[:resumptionToken].present? && (params[:metadataPrefix].present? || params[:set].present? || params[:from].present? || params[:until].present?)
      return error_response("badArgument", "resumptionToken must be exclusive")
    end

    query = normalized_query
    return error_response("badResumptionToken", "Invalid resumptionToken") if query.nil?
    return error_response("badArgument", "Missing metadataPrefix") if query[:metadata_prefix].blank?
    return error_response("cannotDisseminateFormat", "Unsupported metadataPrefix") unless supported_metadata_prefix?(query[:metadata_prefix])

    records, resumption_token = paged_records(query)
    return error_response("noRecordsMatch", "No records match the request") if records.empty?

    build_response do |xml|
      xml.ListIdentifiers do
        records.each do |record|
          render_header(xml, record)
        end

        render_resumption_token(xml, resumption_token, query)
      end
    end
  end

  def list_records_response
    if params[:resumptionToken].present? && (params[:metadataPrefix].present? || params[:set].present? || params[:from].present? || params[:until].present?)
      return error_response("badArgument", "resumptionToken must be exclusive")
    end

    query = normalized_query
    return error_response("badResumptionToken", "Invalid resumptionToken") if query.nil?
    return error_response("badArgument", "Missing metadataPrefix") if query[:metadata_prefix].blank?
    return error_response("cannotDisseminateFormat", "Unsupported metadataPrefix") unless supported_metadata_prefix?(query[:metadata_prefix])

    records, resumption_token = paged_records(query)
    return error_response("noRecordsMatch", "No records match the request") if records.empty?

    build_response do |xml|
      xml.ListRecords do
        records.each do |record|
          xml.record do
            render_header(xml, record)
            render_metadata(xml, record, query[:metadata_prefix])
          end
        end

        render_resumption_token(xml, resumption_token, query)
      end
    end
  end

  def get_record_response
    identifier = params[:identifier].to_s
    metadata_prefix = params[:metadataPrefix].to_s
    return error_response("badArgument", "Missing identifier") if identifier.blank?
    return error_response("badArgument", "Missing metadataPrefix") if metadata_prefix.blank?
    return error_response("cannotDisseminateFormat", "Unsupported metadataPrefix") unless supported_metadata_prefix?(metadata_prefix)

    record = find_by_oai_identifier(identifier)
    return error_response("idDoesNotExist", "Unknown identifier") if record.nil?

    build_response do |xml|
      xml.GetRecord do
        xml.record do
          render_header(xml, record)
          render_metadata(xml, record, metadata_prefix)
        end
      end
    end
  end

  # OAI-PMH asks for the request element to carry no arguments when they were the problem.
  def build_response(echo_arguments: true)
    xml = Builder::XmlMarkup.new(indent: 2)
    xml.instruct!
    xml.OAI_PMH(
      "xmlns" => OAI_NAMESPACE,
      "xmlns:xsi" => "http://www.w3.org/2001/XMLSchema-instance",
      "xsi:schemaLocation" => "#{OAI_NAMESPACE} #{OAI_SCHEMA}"
    ) do
      xml.responseDate Time.now.utc.iso8601
      xml.request(echo_arguments ? request_attributes : {}, request_base_url)
      yield xml
    end
    xml.target!
  end

  def error_response(code, message)
    build_response(echo_arguments: !%w[badVerb badArgument].include?(code)) do |xml|
      xml.error(message, code: code)
    end
  end

  def request_attributes
    params.to_unsafe_h.slice("verb", "identifier", "metadataPrefix", "set", "from", "until", "resumptionToken").compact
  end

  def request_base_url
    "#{request.base_url}#{request.path}"
  end

  def oai_repository_name
    ENV.fetch("OAI_REPOSITORY_NAME", "OpenAIRE-Compliant Repository")
  end

  def oai_admin_email
    ENV.fetch("OAI_ADMIN_EMAIL", "admin@example.org")
  end

  def oai_identifier_prefix
    ENV.fetch("OAI_IDENTIFIER_PREFIX", "oai:example.org")
  end

  def earliest_datestamp
    timestamp = RepositoryRecord.minimum(:updated_at)
    (timestamp || Time.now.utc).to_date.iso8601
  end

  def normalized_query
    if params[:resumptionToken].present?
      token = OaiPmh::ResumptionToken.decode(params[:resumptionToken])
      return nil if token.nil?
      token
    else
      {
        metadata_prefix: params[:metadataPrefix].to_s,
        set: params[:set].to_s.presence,
        from: params[:from].to_s.presence,
        until: params[:until].to_s.presence,
        cursor: 0
      }
    end
  end

  def paged_records(query)
    records = RepositoryRecord.order(updated_at: :asc, id: :asc)
    records = apply_set_filter(records, query[:set])
    records = apply_date_filter(records, query[:from], query[:until])

    total_count = records.count
    cursor = query[:cursor].to_i
    page = records.offset(cursor).limit(PAGE_SIZE)

    next_cursor = cursor + page.size
    token_payload = if next_cursor < total_count
                      query.merge(cursor: next_cursor)
                    end

    [page, token_payload]
  end

  def apply_set_filter(scope, set_spec)
    return scope if set_spec.blank?
    return scope.openaire_eligible if set_spec == "openaire"

    scope.where(set_spec: set_spec)
  end

  def apply_date_filter(scope, from_param, until_param)
    from_time = parse_date(from_param)
    until_time = parse_date(until_param)

    scope = scope.where("updated_at >= ?", from_time.beginning_of_day) if from_time
    scope = scope.where("updated_at <= ?", until_time.end_of_day) if until_time
    scope
  end

  def parse_date(value)
    return nil if value.blank?
    Time.zone.parse(value)&.to_date
  rescue ArgumentError
    nil
  end

  def render_header(xml, record)
    xml.header do
      xml.identifier oai_identifier_for(record)
      xml.datestamp record.updated_at.utc.to_date.iso8601
      record_set_specs(record).each { |spec| xml.setSpec spec }
    end
  end

  def render_metadata(xml, record, metadata_prefix)
    case metadata_prefix
    when "oai_dc"
      render_dc_metadata(xml, record)
    when "oai_openaire"
      render_openaire_metadata(xml, record)
    end
  end

  def render_dc_metadata(xml, record)
    xml.metadata do
      xml.tag!(
        "oai_dc:dc",
        "xmlns:oai_dc" => OAI_DC_NAMESPACE,
        "xmlns:dc" => DC_NAMESPACE,
        "xmlns:xsi" => "http://www.w3.org/2001/XMLSchema-instance",
        "xsi:schemaLocation" => "#{OAI_DC_NAMESPACE} #{OAI_DC_SCHEMA}"
      ) do
        xml.tag!("dc:title", record.title) if record.title.present?
        record.creator_list.each { |creator| xml.tag!("dc:creator", creator) }
        xml.tag!("dc:description", record.description) if record.description.present?
        xml.tag!("dc:publisher", record.publisher) if record.publisher.present?
        xml.tag!("dc:language", record.language) if record.language.present?
        xml.tag!("dc:type", record.resource_type) if record.resource_type.present?
        xml.tag!("dc:date", record.publication_date.iso8601) if record.publication_date.present?
        xml.tag!("dc:rights", record.rights) if record.rights.present?
        xml.tag!("dc:rights", record.license) if record.license.present?
        xml.tag!("dc:identifier", record.doi) if record.doi.present?
        xml.tag!("dc:identifier", record.resource_url) if record.resource_url.present?
        if record.project_identifier.present?
          xml.tag!("dc:relation", "info:eu-repo/grantAgreement/#{record.project_identifier}")
        end
      end
    end
  end

  def render_openaire_metadata(xml, record)
    xml.metadata do
      xml.tag!(
        "oaf:entity",
        "xmlns:oaf" => OAI_OPENAIRE_NAMESPACE,
        "xmlns:xsi" => "http://www.w3.org/2001/XMLSchema-instance",
        "xsi:schemaLocation" => "#{OAI_OPENAIRE_NAMESPACE} #{OAI_OPENAIRE_SCHEMA}"
      ) do
        xml.tag!("oaf:result") do
          render_oaf_title(xml, record)
          render_oaf_result_type(xml, record)
          xml.tag!("oaf:dateofacceptance", record.publication_date.iso8601) if record.publication_date.present?
          xml.tag!("oaf:publisher", record.publisher) if record.publisher.present?
          render_oaf_language(xml, record)
          xml.tag!("oaf:description", record.description) if record.description.present?
          render_oaf_pid(xml, record)
          render_oaf_best_license(xml, record)
          render_oaf_collected_from(xml)
          render_oaf_original_id(xml, record)
        end
      end
    end
  end

  def render_resumption_token(xml, token_payload, query)
    # The last page of a resumed list still carries a token element, left empty.
    return if token_payload.blank? && params[:resumptionToken].blank?

    token = token_payload.present? ? OaiPmh::ResumptionToken.encode(token_payload) : ""
    xml.resumptionToken(
      { completeListSize: total_records(query), cursor: query[:cursor].to_i },
      token
    )
  end

  def total_records(query)
    scope = RepositoryRecord.order(updated_at: :asc, id: :asc)
    scope = apply_set_filter(scope, query[:set])
    scope = apply_date_filter(scope, query[:from], query[:until])
    scope.count
  end

  def record_set_specs(record)
    specs = []
    specs << "openaire" if record.openaire_eligible?
    specs << record.set_spec if record.set_spec.present?
    specs.uniq
  end

  def oai_identifier_for(record)
    record.oai_identifier.presence || "#{oai_identifier_prefix}:#{record.id}"
  end

  def supported_metadata_prefix?(prefix)
    %w[oai_dc oai_openaire].include?(prefix)
  end

  def render_oaf_title(xml, record)
    return if record.title.blank?

    xml.tag!(
      "oaf:title",
      record.title,
      classid: "main",
      classname: "Main Title",
      schemeid: "dnet:dataCite_title",
      schemename: "dnet:dataCite_title"
    )
  end

  def render_oaf_result_type(xml, record)
    value = record.resource_type.to_s.downcase
    class_id = value == "dataset" ? "dataset" : "publication"
    class_name = value == "dataset" ? "dataset" : "publication"

    xml.tag!(
      "oaf:resulttype",
      class_name,
      classid: class_id,
      classname: class_name,
      schemeid: "dnet:result_typologies",
      schemename: "dnet:result_typologies"
    )
  end

  def render_oaf_language(xml, record)
    return if record.language.blank?

    xml.tag!(
      "oaf:language",
      record.language,
      classid: record.language,
      classname: record.language,
      schemeid: "dnet:languages",
      schemename: "dnet:languages"
    )
  end

  def render_oaf_pid(xml, record)
    return if record.doi.blank?

    xml.tag!(
      "oaf:pid",
      record.doi,
      classid: "doi",
      classname: "DOI",
      schemeid: "dnet:pid_types",
      schemename: "dnet:pid_types"
    )
  end

  def render_oaf_best_license(xml, record)
    access = record.open_access? ? "OPEN" : "CLOSED"
    xml.tag!(
      "oaf:bestlicense",
      access,
      classid: access.downcase,
      classname: access,
      schemeid: "dnet:access_modes",
      schemename: "dnet:access_modes"
    )
  end

  def render_oaf_collected_from(xml)
    xml.tag!(
      "oaf:collectedfrom",
      id: oai_identifier_prefix,
      name: oai_repository_name
    )
  end

  def render_oaf_original_id(xml, record)
    original_id = record.resource_url.presence || oai_identifier_for(record)
    xml.tag!("oaf:originalId", original_id) if original_id.present?
  end

  def find_by_oai_identifier(identifier)
    record = RepositoryRecord.find_by(oai_identifier: identifier)
    return record if record.present?

    # Records without a stored identifier are addressed as "<prefix>:<database id>".
    local_id = identifier.delete_prefix("#{oai_identifier_prefix}:")
    return unless local_id.match?(/\A\d+\z/)

    record = RepositoryRecord.find_by(id: local_id)
    record if record && oai_identifier_for(record) == identifier
  end
end
