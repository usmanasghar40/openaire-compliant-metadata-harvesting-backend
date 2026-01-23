require "base64"
require "json"

module OaiPmh
  class ResumptionToken
    def self.encode(payload)
      Base64.urlsafe_encode64(JSON.generate(payload))
    end

    def self.decode(token)
      JSON.parse(Base64.urlsafe_decode64(token), symbolize_names: true)
    rescue JSON::ParserError, ArgumentError
      nil
    end
  end
end
