require "rails_helper"

RSpec.describe "GET /api/v1/books query count", type: :request do
  def queries_for
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name].in?([ "SCHEMA", "TRANSACTION" ]) }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { yield }
    count
  end

  def add_borrowed_book(serial_number)
    reader = Reader.create!(card_number: serial_number, name: "Reader #{serial_number}", email: "r#{serial_number}@example.test")
    Book.create!(serial_number:, title: "Title", author: "Author").borrow!(reader)
  end

  it "does not grow with the number of books" do
    add_borrowed_book(100_001)
    baseline = queries_for { get "/api/v1/books" }

    5.times { |i| add_borrowed_book(100_010 + i) }

    expect(queries_for { get "/api/v1/books" }).to eq(baseline)
  end
end
