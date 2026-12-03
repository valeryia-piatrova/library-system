require "swagger_helper"

RSpec.describe "Books API", type: :request do
  path "/api/v1/books" do
    get("List books") do
      tags "Books"
      produces "application/json"
      parameter name: :after, in: :query, type: :integer, required: false,
        description: "Return books with a serial number greater than this one"

      response(200, "books listed without borrowing history") do
        let(:after) { nil }
        before { Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin") }
        schema type: :array, items: { "$ref" => "#/components/schemas/BookSummary" }
        run_test! do |response|
          expect(response.parsed_body.sole).not_to have_key("borrowings")
        end
      end

      response(200, "books listed one page at a time") do
        let(:after) { 100_001 }
        before do
          stub_const("Api::V1::BooksController::PAGE_SIZE", 2)
          4.times { Book.create!(serial_number: 100_001 + it, title: "Book", author: "A") }
        end
        schema type: :array, items: { "$ref" => "#/components/schemas/BookSummary" }
        run_test! do |response|
          expect(response.parsed_body.pluck("serial_number")).to eq([ 100_002, 100_003 ])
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

  path "/api/v1/books/{serial_number}/borrow" do
    parameter name: :serial_number, in: :path, type: :integer, required: true
    post("Borrow a book") do
      tags "Books"
      consumes "application/json"
      produces "application/json"
      parameter name: :request_body, in: :body, schema: { "$ref" => "#/components/schemas/BorrowRequest" }
      response(201, "book borrowed") do
        let(:serial_number) { Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin").serial_number }
        let(:request_body) do
          Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test")
          { reader_card_number: 654_321 }
        end
        schema "$ref" => "#/components/schemas/Book"
        run_test!
      end
      response(400, "reader card number missing") do
        let(:serial_number) { Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin").serial_number }
        let(:request_body) { {} }
        schema "$ref" => "#/components/schemas/Error"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("bad_request")
        end
      end
      response(404, "reader not found") do
        let(:serial_number) { Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin").serial_number }
        let(:request_body) { { reader_card_number: 999_999 } }
        schema "$ref" => "#/components/schemas/Error"
        run_test! do |response|
          expect(Book.find_by(serial_number: 123_456)).to be_available
        end
      end
      response(409, "book already borrowed") do
        let(:serial_number) do
          book = Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin")
          reader = Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test")
          book.borrow!(reader)
          book.serial_number
        end
        let(:request_body) { { reader_card_number: 654_321 } }
        schema "$ref" => "#/components/schemas/Error"
        run_test!
      end
      response(409, "reader has overdue borrowings") do
        let(:serial_number) { Book.create!(serial_number: 123_459, title: "Another book", author: "A. Author").serial_number }
        let(:request_body) do
          reader = Reader.create!(card_number: 654_322, name: "Late Reader", email: "late@example.test")
          Book.create!(serial_number: 123_460, title: "Overdue book", author: "A. Author").borrow!(reader, at: 40.days.ago)
          { reader_card_number: reader.card_number }
        end
        schema "$ref" => "#/components/schemas/Error"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("reader_has_overdue_borrowings")
        end
      end
      response(409, "reader is at the borrowing limit") do
        let(:serial_number) { Book.create!(serial_number: 199_999, title: "One too many", author: "A. Author").serial_number }
        let(:request_body) do
          reader = Reader.create!(card_number: 654_323, name: "Busy Reader", email: "busy@example.test")
          Reader::BORROWING_LIMIT.times { Book.create!(serial_number: 190_000 + it, title: "Book", author: "A. Author").borrow!(reader) }
          { reader_card_number: reader.card_number }
        end
        schema "$ref" => "#/components/schemas/Error"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("borrowing_limit_reached")
        end
      end
    end
  end

  path "/api/v1/books/{serial_number}/return" do
    parameter name: :serial_number, in: :path, type: :integer, required: true
    post("Return a book") do
      tags "Books"
      produces "application/json"
      response(200, "book returned") do
        let(:serial_number) do
          book = Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin")
          book.borrow!(Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test"))
          book.serial_number
        end
        schema "$ref" => "#/components/schemas/Book"
        run_test!
      end
      response(409, "book is not borrowed") do
        let(:serial_number) { Book.create!(serial_number: 123_456, title: "The Dispossessed", author: "Ursula K. Le Guin").serial_number }
        schema "$ref" => "#/components/schemas/Error"
        run_test! do |response|
          expect(response.parsed_body.dig("error", "code")).to eq("invalid_transition")
          expect(response.parsed_body.dig("error", "message")).to eq("Cannot return: book is available")
        end
      end
    end
  end
end
