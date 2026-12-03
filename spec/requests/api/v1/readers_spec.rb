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

  path "/api/v1/readers/{card_number}/borrowings" do
    parameter name: :card_number, in: :path, type: :integer, required: true
    parameter name: :status, in: :query, required: false, schema: { type: :string, enum: %w[active overdue] }, description: "Only open loans, or only open loans past their due date"

    get("List a reader's borrowings") do
      tags "Readers"
      produces "application/json"

      let(:card_number) { 654_321 }
      let(:status) { nil }

      before do
        reader = Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test")
        returned = Book.create!(serial_number: 222_222, title: "Returned", author: "B")
        returned.borrow!(reader, at: 5.days.ago)
        returned.return!
        late = Book.create!(serial_number: 111_111, title: "Late", author: "A")
        late.borrow!(reader, at: 40.days.ago)
      end

      response(200, "borrowings listed, newest first") do
        schema type: :array, items: { "$ref" => "#/components/schemas/ReaderBorrowing" }
        run_test! do |response|
          expect(response.parsed_body.map { it.dig("book", "title") }).to eq(%w[Returned Late])
        end
      end

      response(200, "overdue borrowings only") do
        let(:status) { "overdue" }
        schema type: :array, items: { "$ref" => "#/components/schemas/ReaderBorrowing" }
        run_test! do |response|
          expect(response.parsed_body).to contain_exactly(a_hash_including("overdue" => true, "book" => a_hash_including("title" => "Late")))
        end
      end

      response(404, "reader not found") do
        let(:card_number) { 999_999 }
        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end
  end
end
