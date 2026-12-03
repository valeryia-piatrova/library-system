require "rails_helper"

RSpec.describe BorrowingReminderScanJob do
  include ActiveSupport::Testing::TimeHelpers

  it "queues one delivery job per reader for borrowings due today or in three days" do
    today = Time.zone.local(2026, 12, 4, 9)
    reader = Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test")
    travel_to(today) do
      due_in_0_days = Book.create!(serial_number: 123_456, title: "Today", author: "A").borrow!(reader, at: today - 30.days + 1.hour)
      due_in_3_days = Book.create!(serial_number: 123_457, title: "Soon", author: "B").borrow!(reader, at: today - 27.days)
      Book.create!(serial_number: 123_459, title: "In 2 days", author: "D").borrow!(reader, at: today - 28.days)
      Book.create!(serial_number: 123_460, title: "Later", author: "E").borrow!(reader, at: today - 26.days)
      Book.create!(serial_number: 123_461, title: "Overdue", author: "F").borrow!(reader, at: today - 31.days)
      other_reader = Reader.create!(card_number: 654_322, name: "Bea Reader", email: "bea@example.test")
      Book.create!(serial_number: 123_458, title: "Other", author: "C").borrow!(other_reader, at: today - 30.days + 1.hour)
      described_class.perform_now

      jobs = ActiveJob::Base.queue_adapter.enqueued_jobs.select { |job| job[:job] == BorrowingReminderJob }
      expect(jobs.size).to eq(2)
      expect(jobs.map { |job| job[:args].first }).to contain_exactly(reader.id, other_reader.id)
      expect(jobs.find { |job| job[:args].first == reader.id }[:args].last).to contain_exactly(due_in_0_days.id, due_in_3_days.id)
    end
  end

  it "logs when it starts and finishes" do
    allow(Rails.logger).to receive(:info)

    described_class.perform_now

    expect(Rails.logger).to have_received(:info).with("Reminder scan started").ordered
    expect(Rails.logger).to have_received(:info).with("Reminder scan finished: 0 readers, 0 loans").ordered
  end

  it "skips loans whose reminder already went out" do
    today = Time.zone.local(2026, 12, 4, 9)
    reader = Reader.create!(card_number: 654_321, name: "Ada Reader", email: "ada@example.test")
    travel_to(today) do
      Book.create!(serial_number: 123_456, title: "Soon", author: "A").borrow!(reader, at: today - 27.days).update!(three_day_reminder_sent: true)

      expect { described_class.perform_now }.not_to have_enqueued_job(BorrowingReminderJob)
    end
  end

  it "runs again when the worker starts after 9:00, in case the daily run was missed" do
    allow(described_class).to receive(:enqueued_today?).and_return(false)

    expect { travel_to(Time.zone.local(2026, 12, 4, 8, 59)) { described_class.perform_if_missed } }.not_to have_enqueued_job(described_class)
    expect { travel_to(Time.zone.local(2026, 12, 4, 11)) { described_class.perform_if_missed } }.to have_enqueued_job(described_class).once
  end

  it "does not enqueue a catch-up scan if today's scan already exists" do
    allow(described_class).to receive(:enqueued_today?).and_return(true)

    expect { travel_to(Time.zone.local(2026, 12, 4, 11)) { described_class.perform_if_missed } }.not_to have_enqueued_job(described_class)
  end
end
