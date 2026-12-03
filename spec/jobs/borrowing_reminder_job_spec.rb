require "rails_helper"

RSpec.describe BorrowingReminderJob do
  include ActiveSupport::Testing::TimeHelpers

  before { allow(Rails.env).to receive(:development?).and_return(true) }

  let(:reader) { Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test") }
  let(:today) { Time.zone.local(2026, 12, 4, 9) }

  def lend(serial_number, title, at:)
    Book.create!(serial_number:, title:, author: "Author").borrow!(reader, at:)
  end

  it "logs one rendered email covering every active loan it was given" do
    logged = []
    allow(Rails.logger).to receive(:info) { |message| logged << message }

    travel_to(today) do
      due_in_0_days = lend(123_456, "Due today", at: today - 30.days + 1.hour)
      due_in_3_days = lend(123_457, "Due soon", at: today - 27.days)
      returned = lend(123_458, "Returned", at: today - 30.days + 1.hour).tap { it.book.return! }

      described_class.perform_now(reader.id, [ due_in_0_days.id, due_in_3_days.id, returned.id ])
    end

    email = logged.grep(/Reminder email/).sole
    expect(email).to include("to=ada@example.test", "Hello Ada Reader,", "return these books today:\n- Due today", "due in 3 days, on 2026-12-07:\n- Due soon")
    expect(email).not_to include("Returned")
  end

  it "sends each reminder once, even when the job runs again" do
    allow(Rails.logger).to receive(:info)

    borrowing = lend(123_456, "Due soon", at: today - 27.days)

    travel_to(today) { 2.times { described_class.perform_now(reader.id, [ borrowing.id ]) } }
    expect(Rails.logger).to have_received(:info).with(/Reminder email/).once
    expect(borrowing.reload).to have_attributes(three_day_reminder_sent: true, due_today_reminder_sent: false)

    travel_to(borrowing.due_at) { described_class.perform_now(reader.id, [ borrowing.id ]) }
    expect(Rails.logger).to have_received(:info).with(/Reminder email/).twice
    expect(borrowing.reload.due_today_reminder_sent).to be(true)
  end

  it "does not log the mock email outside development unless enabled" do
    allow(Rails.env).to receive(:development?).and_return(false)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("ENABLE_REMINDER_EMAIL_LOGGING").and_return(nil)
    allow(Rails.logger).to receive(:info)
    borrowing = lend(123_456, "Due soon", at: today - 27.days)

    travel_to(today) { described_class.perform_now(reader.id, [ borrowing.id ]) }

    expect(Rails.logger).not_to have_received(:info).with(/Reminder email/)
    expect(borrowing.reload.three_day_reminder_sent).to be(false)
  end

  it "does not log the mock email outside development unless enabled" do
    allow(Rails.env).to receive(:development?).and_return(false)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("ENABLE_REMINDER_EMAIL_LOGGING").and_return(nil)
    allow(Rails.logger).to receive(:info)
    borrowing = lend(123_456, "Due soon", at: today - 27.days)

    travel_to(today) { described_class.perform_now(reader.id, [ borrowing.id ]) }

    expect(Rails.logger).not_to have_received(:info).with(/Reminder email/)
    expect(borrowing.reload.three_day_reminder_sent).to be(false)
  end

  it "logs the mock email when explicitly enabled outside development" do
    allow(Rails.env).to receive(:development?).and_return(false)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("ENABLE_REMINDER_EMAIL_LOGGING").and_return("true")
    allow(Rails.logger).to receive(:info)
    borrowing = lend(123_456, "Due soon", at: today - 27.days)

    travel_to(today) { described_class.perform_now(reader.id, [ borrowing.id ]) }

    expect(Rails.logger).to have_received(:info).with(/Reminder email/)
    expect(borrowing.reload.three_day_reminder_sent).to be(true)
  end

  it "logs nothing when every loan was already returned" do
    borrowing = lend(123_456, "Returned", at: today - 30.days).tap { it.book.return! }
    allow(Rails.logger).to receive(:info)

    described_class.perform_now(reader.id, [ borrowing.id ])

    expect(Rails.logger).not_to have_received(:info).with(/Reminder email/)
  end

  it "warns when the reader no longer exists" do
    allow(Rails.logger).to receive(:warn)

    described_class.perform_now(999, [ 1 ])

    expect(Rails.logger).to have_received(:warn).with("Borrowing reminder skipped: reader 999 not found")
  end
end
