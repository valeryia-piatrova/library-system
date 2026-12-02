require "rails_helper"

RSpec.describe Borrowing do
  include ActiveSupport::Testing::TimeHelpers

  let(:reader) { Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test") }

  def lend(serial_number, at: Time.current)
    Book.create!(serial_number:, title: "Book #{serial_number}", author: "Author").borrow!(reader, at:)
  end

  it "sets the due date 30 days after checkout" do
    borrowed_at = Time.zone.local(2026, 12, 4, 9)

    borrowing = travel_to(borrowed_at) { lend(123_456) }

    expect(borrowing.due_at).to eq(borrowed_at + 30.days)
  end

end
