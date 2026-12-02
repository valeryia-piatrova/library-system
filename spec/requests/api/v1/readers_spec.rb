require "swagger_helper"

RSpec.describe "Readers API", type: :request do
  path "/api/v1/readers" do
    post("Register a reader") do
      tags "Readers"
      consumes "application/json"
      produces "application/json"
      parameter name: :reader, in: :body, schema: {
        type: :object,
        required: %w[card_number name email],
        properties: { card_number: { type: :integer, minimum: 100000, maximum: 999999 }, name: { type: :string }, email: { type: :string, format: :email } }
      }
      response(201, "reader registered") do
        let(:reader) { { card_number: 654_321, name: "Ada Reader", email: "ada@example.test" } }
        schema "$ref" => "#/components/schemas/Reader"
        run_test!
      end
    end
  end

  path "/api/v1/readers/{card_number}" do
    parameter name: :card_number, in: :path, type: :integer, required: true
    get("Show a reader") do
      tags "Readers"
      produces "application/json"
      response(200, "reader found") do
        let(:card_number) { Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test").card_number }
        schema "$ref" => "#/components/schemas/Reader"
        run_test!
      end
    end
  end
end
