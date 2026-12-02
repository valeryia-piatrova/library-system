require "swagger_helper"

RSpec.describe "Books API", type: :request do
  path "/api/v1/books" do
    get("List books") do
      tags "Books"
      produces "application/json"
      response(200, "books listed without borrowing history") do
        before { Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin") }
        schema type: :array, items: { "$ref" => "#/components/schemas/BookSummary" }
        run_test! do |response|
          expect(response.parsed_body.sole).not_to have_key("borrowings")
        end
      end
    end

    post("Create a book") do
      tags "Books"
      consumes "application/json"
      produces "application/json"
      parameter name: :book, in: :body, schema: {
        type: :object,
        required: %w[serial_number title author],
        properties: { serial_number: { type: :integer, minimum: 100000, maximum: 999999 }, title: { type: :string }, author: { type: :string } }
      }
      response(201, "book created") do
        let(:book) { { serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin" } }
        schema "$ref" => "#/components/schemas/Book"
        run_test!
      end
      response(422, "invalid book") do
        let(:book) { { serial_number: 12, title: "", author: "" } }
        schema "$ref" => "#/components/schemas/Error"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("validation_failed")
        end
      end
    end
  end

  path "/api/v1/books/{serial_number}" do
    parameter name: :serial_number, in: :path, type: :integer, required: true

    get("Show book") do
      tags "Books"
      produces "application/json"
      parameter name: :borrowings, in: :query, type: :boolean, required: false, description: "Include the book's borrowing history"
      response(200, "book found") do
        let(:serial_number) { Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin").serial_number }
        schema "$ref" => "#/components/schemas/Book"
        run_test! do |response|
          expect(response.parsed_body).not_to have_key("borrowings")
        end
      end
      response(200, "book found with borrowing history") do
        let(:serial_number) do
          book = Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin")
          book.borrow!(Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test"))
          book.return!
          book.serial_number
        end
        let(:borrowings) { true }
        schema "$ref" => "#/components/schemas/Book"
        run_test! do |response|
          expect(response.parsed_body.fetch("borrowings").size).to eq(1)
        end
      end
      response(404, "book not found") do
        let(:serial_number) { 999_999 }
        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
    end

    delete("Delete an available book") do
      tags "Books"
      response(204, "book deleted") do
        let(:book) do
          book = Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin")
          book.borrow!(Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test"))
          book.return!
          book
        end
        let(:serial_number) { book.serial_number }
        run_test! do
          expect(Book.find_by(serial_number:)).to be_nil
          book_version = PaperTrail::Version.where(item_type: "Book", item_id: book.id, event: "destroy").sole
          borrowing_version = PaperTrail::Version.where(item_type: "Borrowing", event: "destroy").sole
          expect(book_version.object).to include("The Dispossessed")
          expect(borrowing_version.object).to include("book_id", "reader_id")
        end
      end
    end
  end
end
