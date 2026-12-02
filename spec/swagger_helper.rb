require "rails_helper"
require "json"

RSpec.configure do |config|
  config.openapi_root = Rails.root.join("swagger").to_s
  config.openapi_specs = {
    "v1/swagger.json" => {
      openapi: "3.0.1",
      info: { title: "Library Management API", version: "v1" },
      servers: [ { url: "http://{defaultHost}", variables: { defaultHost: { default: "localhost:3000" } } } ],
      paths: {},
      components: {
        schemas: Dir[Rails.root.join("spec/swagger/schemas/*.json")].to_h do |file|
          [ File.basename(file, ".json"), JSON.parse(File.read(file)) ]
        end
      }
    }
  }
  config.openapi_format = :json
end
