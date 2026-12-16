require "test_helper"

class OaiPmhTest < ActionDispatch::IntegrationTest
  setup do
    Rails.application.load_seed
  end

  def oai(params)
    get "/oai", params: params
    assert_response :success
    Nokogiri::XML(response.body) { |config| config.strict }.tap(&:remove_namespaces!)
  end

  def titles(doc)
    doc.xpath("//title").map(&:text)
  end

  def error_code(doc)
    doc.at_xpath("//error")&.[]("code")
  end

  test "Identify describes the repository" do
    doc = oai(verb: "Identify")
    assert_equal "2.0", doc.at_xpath("//protocolVersion").text
    assert_equal "Identify", doc.at_xpath("//request")["verb"]
  end

  test "both metadata formats are advertised" do
    doc = oai(verb: "ListMetadataFormats")
    assert_equal %w[oai_dc oai_openaire], doc.xpath("//metadataPrefix").map(&:text)
  end

  test "the openaire set keeps open or funded records and drops the closed report" do
    all = oai(verb: "ListRecords", metadataPrefix: "oai_dc")
    openaire = oai(verb: "ListRecords", metadataPrefix: "oai_dc", set: "openaire")
    assert_equal 3, titles(all).size
    assert_equal 2, titles(openaire).size
    refute_includes titles(openaire), "Closed Access Technical Report"
  end

  test "GetRecord renders the OpenAIRE mapping" do
    doc = oai(verb: "GetRecord", metadataPrefix: "oai_openaire", identifier: "oai:example.org:record-1")
    assert_equal "OPEN", doc.at_xpath("//bestlicense").text
    assert_equal "10.1234/example.oa.1", doc.at_xpath("//pid").text
  end

  test "identifiers from another repository are not resolved" do
    id = RepositoryRecord.first.id
    doc = oai(verb: "GetRecord", metadataPrefix: "oai_dc", identifier: "oai:elsewhere.org:#{id}")
    assert_equal "idDoesNotExist", error_code(doc)
  end

  test "bad verbs and arguments are reported without echoing them" do
    bad_verb = oai(verb: "Nonsense")
    assert_equal "badVerb", error_code(bad_verb)
    assert_nil bad_verb.at_xpath("//request")["verb"]

    missing = oai(verb: "ListRecords")
    assert_equal "badArgument", error_code(missing)
    assert_nil missing.at_xpath("//request")["verb"]
  end

  test "paging returns a token, then an empty one on the last page" do
    27.times { |i| RepositoryRecord.create!(title: "Extra #{i}", creators: ["A. Author"]) }

    first = oai(verb: "ListIdentifiers", metadataPrefix: "oai_dc")
    assert_equal 25, first.xpath("//header").size
    token = first.at_xpath("//resumptionToken")
    assert_equal "30", token["completeListSize"]

    last = oai(verb: "ListIdentifiers", resumptionToken: token.text)
    assert_equal 5, last.xpath("//header").size
    assert_equal "", last.at_xpath("//resumptionToken").text
  end

  test "a resumption token cannot be combined with other arguments" do
    doc = oai(verb: "ListRecords", resumptionToken: "abc", metadataPrefix: "oai_dc")
    assert_equal "badArgument", error_code(doc)
  end

  test "from and until select records by datestamp" do
    RepositoryRecord.find_by!(oai_identifier: "oai:example.org:record-3").update_columns(updated_at: Time.utc(2020, 1, 15))
    doc = oai(verb: "ListRecords", metadataPrefix: "oai_dc", until: "2020-12-31")
    assert_equal ["Closed Access Technical Report"], titles(doc)
  end
end
