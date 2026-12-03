class BorrowingReminderJob < ApplicationJob
  SUBJECT = "Library book return reminder".freeze

  queue_as :default
  retry_on StandardError, wait: 5.minutes, attempts: 3

  def perform(reader_id, borrowing_ids)
    reader = Reader.find_by(id: reader_id)
    return logger.warn("Borrowing reminder skipped: reader #{reader_id} not found") unless reader

    Borrowing.transaction do
      borrowings = reader.borrowings.to_remind.includes(:book).where(id: borrowing_ids).lock.to_a
      return if borrowings.empty?

      due_in_0_days, due_in_3_days = borrowings.partition { it.due_at.to_date == Time.zone.today }
      body = ActionController::Base.render(template: "borrowing_reminders/digest", formats: :text, locals: { reader:, due_in_0_days:, due_in_3_days: })

      if Rails.env.development? || ApplicationHelper.string_to_boolean(ENV["ENABLE_REMINDER_EMAIL_LOGGING"])
        logger.info("Reminder email to=#{reader.email} subject=#{SUBJECT.inspect}\n#{body}")
        Borrowing.where(id: due_in_0_days).update_all(due_today_reminder_sent: true)
        Borrowing.where(id: due_in_3_days).update_all(three_day_reminder_sent: true)
      end
    end
  end
end
