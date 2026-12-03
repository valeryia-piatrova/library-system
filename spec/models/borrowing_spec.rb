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

  it "selects active borrowings due today or in three days that have not been reminded" do
    today = Time.zone.local(2026, 12, 4, 9)
    due_today = due_in_three_days = nil
    travel_to(today) do
      due_today = lend(123_456, at: today - 30.days + 1.hour)
      due_in_three_days = lend(123_457, at: today - 27.days)
      already_reminded = lend(123_458, at: today - 27.days)
      already_reminded.update!(three_day_reminder_sent: true)
      not_due = lend(123_459, at: today - 28.days)
      lend(123_460, at: today - 30.days + 1.hour).book.return!

      expect(Borrowing.to_remind).to contain_exactly(due_today, due_in_three_days)
    end
  end
end
